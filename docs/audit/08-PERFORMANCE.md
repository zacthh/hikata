# 08 — Performa & Efisiensi

Analisis ini berbasis pembacaan kode dan arsitektur data; **tidak ada profiling runtime,
pengukuran DevTools, atau monitoring Firestore produksi** yang dilakukan. Semua angka beban
di bawah adalah konsekuensi logis dari kode (jumlah panggilan/scan), bukan hasil ukur
lapangan. Perbaikan performa harus dimulai dengan baseline (lihat §7).

## 1. Ringkasan Temuan

| Area | ID | Masalah inti | Dampak | Effort |
|---|---|---|---|---|
| Firestore read/write | HIK-011 | Baca progres menulis streak + 3× baca dokumen user, 2× stats | Biaya baca/tulis naik di setiap buka Profil/Progres | M |
| Firestore read | HIK-012 | `getQuizStats` dan `getQuizHistory` scan seluruh riwayat tanpa limit | Latensi & biaya tumbuh linear dengan pemakaian | M–L |
| Firestore write | HIK-042 | `updateSrsStat` transaksi tulis per jawaban kuis, tidak pernah dibaca | 10 tulis ekstra per kuis untuk data mati | S (hapus) / M (jika dipakai) |
| Firestore write | HIK-010 | `claimMission` + `addXp` dua operasi terpisah | Dua round-trip + risiko double write | M |
| Startup | HIK-013 | Splash delay tetap 4 detik | Cold start terasa lambat | S |
| Startup | HIK-017 | `initializeApp` tanpa penanganan; tidak ada error boundary | Kegagalan konfigurasi = layar putih tanpa info | S |
| Startup/Resume | HIK-041 | Jadwal notifikasi ulang tiap resume; exact alarm | Kerja latar berulang, error di perangkat tertentu | M |
| Render | HIK-037 | `setState` seluruh layar per `onPanUpdate`, `shouldRepaint` salah | Jank saat menulis; coretan bisa tidak muncul | S–M |
| Render/Resource | HIK-032 | `FlutterTts` ketiga di layar Kamus; dispose tidak tuntas | Memori & inisialisasi engine berlebih | S |
| Render | HIK-039 | `FutureBuilder(PackageInfo.fromPlatform())` langsung di `build` | Pemanggilan platform berulang saat rebuild | S |
| Resource leak | HIK-043 | `authStateChanges.listen` tanpa `dispose`/cancel | Listener/provider menumpuk saat provider dibuat ulang | S |
| Interaksi | HIK-005 | Delay buatan 900 ms setelah register | Waktu tunggu sia-sia | S |
| Data payload | HIK-002, HIK-028 | Foto base64 di dokumen user; dokumen penuh di leaderboard | Payload besar di setiap read; risiko >1 MiB | M |
| Jaringan/offline | HIK-003 | Error ditelan; tidak ada state retry/offline | UX tampak "berhasil" lalu data hilang; sulit diagnosa | M–L |
| Observabilitas | HIK-045 | Tidak ada crash/performance monitoring | Performa regresi tak terdeteksi | M |

## 2. Beban Firestore per Alur

Semua method `FirebaseDataService` memakai SDK client (tanpa cache lokal yang dikonfigurasi
eksplisit/offline persistence). Angka di bawah adalah jumlah **panggilan** yang terlihat di
kode; jumlah dokumen aktual bergantung data produksi (unverified).

### 2.1 Buka Beranda (`MissionProvider.loadMissions`, `provider_misi.dart:50-130`)
1. `getClaimedMissions(uid, today)` → 1 query `claimed_missions.where('date')` (`:386-401`).
2. `getStreak(uid)` → `getUser(uid)` → 1 read dokumen user (`:252-254`, `:18-28`).
3. `hasLearnedCharacterOn(uid, today)` → query rentang `learned_characters` (`:332-346`);
   selalu kosong karena bug format tanggal (HIK-001), tetapi tetap 1 round-trip.
4. `getQuizStats(uid)` → `.get()` **seluruh** `quiz_history` lalu loop semua dokumen
   (`:181-223`) — HIK-012.
5. `ProfileProvider` mungkin juga sudah memuat data profil saat login; tidak ada cache
   bersama yang mencegah duplikasi.

**Total minimal 4 round-trip Firestore** setiap Beranda dimuat ulang; salah satunya scan
riwayat tanpa batas. Dengan N riwayat kuis per pengguna, biaya dokumen terbaca = O(N) setiap
kali.

### 2.2 Buka Profil / `loadProfileData` (`provider_profil.dart:65-144`)
Urutan panggilan:
- `getUser(uid)` → 1 read user.
- `getStreak(uid)` → read user lagi.
- `getQuizStats(uid)` → scan seluruh `quiz_history` (O(N)).
- `getProgress(uid)` → alias `getUser(uid)` + memanggil `getQuizStats` lagi di dalam
  `layanan_progres.dart:27` + `getAndUpdateStreak()` yang membaca user dan **bisa menulis**
  `updateStreak` (`layanan_progres.dart:98-163`).
- `getTotalMissionXP(uid)` → `.get()` seluruh `claimed_missions` (`:403-419`).
- `getLearnedCharacters(uid)` → `.get()` seluruh `learned_characters` (maks 184 dokumen).
- `getUnlockedAchievements(uid)` → `.get()` achievement; lalu `_checkAchievementsUnlock`
  dapat menulis badge baru (`:146-166`).

**Konsekuensi kode:** ±5 pembacaan dokumen user yang sama (langsung + lewat getStreak/
getProgress/streak), 2× scan penuh `quiz_history`, 1× scan `claimed_missions`, 1×
`learned_characters`, 1× `achievements`, plus potensi 1–3 write (streak reset + badge).
Ini **satu** pembukaan Profil. HIK-011 + HIK-012.

### 2.3 Kuis (`layar_kuis.dart`)
- Setiap jawaban: `ProgressService.updateSrsStat` (`:143`) → transaksi write per jawaban
  (`firebase_data_service.dart:425-462`) — 10 soal = 10 transaksi tulis, tidak pernah dibaca
  (HIK-042).
- Saat selesai: `handleQuizSubmission` (insert history 1 write, updateProgress 1 write,
  logout streak? lihat layanan) → hasil kuis memanggil `profileProv.refresh()` →
  `loadProfileData` penuh (lihat §2.2) — HIK-011/012.
- Klaim misi: `get` + `set` + `addXp` transaksi (3 round-trip; non-atomik HIK-010).

### 2.4 Leaderboard (`layar_papan_peringkat.dart`, `getTopUsersByXp:82-94`)
- 1 query `users.orderBy('xp').limit(50)` — jumlah dokumen dibatasi 50, tetapi setiap dokumen
  membawa **seluruh field** termasuk `photoUrl` base64 (HIK-002, HIK-028) → size dokumen bisa
  ratusan KB × 50; latensi & kuota transfer membengkak. Jika rules belum mengizinkan list,
  query gagal dan error ditelan menjadi daftar kosong (HIK-003/016).

### 2.5 Login / Register / Splash
- Register: Auth create + dokumen user + delay UI 900 ms (HIK-005).
- Login: Auth sign-in + `get` + `update` `lastActive` (`firebase_auth_service.dart:70-83`)
  = 3 round-trip.
- Splash: `Timer(Duration(seconds: 4))` (`layar_splash.dart:49`) — 4 detik tetap walau
  inisialisasi selesai lebih cepat.
- `main.dart:29-42` memanggil `scheduleInactivityReminder` di start dan setiap `resumed`;
  tiap panggilan menjalankan inisialisasi timezone + `zonedSchedule` exact (HIK-041).

### 2.6 Start/resume & notifikasi
- `scheduleInactivityReminder` setiap resume → permintaan exact alarm berulang; di perangkat
  yang membatasi exact alarm, exception (bila ada) ditangkap; tetap ada overhead platform
  channel. `cancelAll` hanya membatalkan id 101 (`layanan_notifikasi.dart:247-255`), sehingga
  jadwal lain dapat menumpuk.

## 3. Startup & Waktu Tunggu Persepsi

| Tahap | Lokasi | Catatan |
|---|---|---|
| `WidgetsFlutterBinding.ensureInitialized` | `main.dart` | normal |
| `Firebase.initializeApp` | `main.dart:23` | tanpa try/catch (HIK-017); kita tidak punya baseline durasi |
| Inisialisasi timezone & notifikasi | `main.dart:29-42` | di await sebelum runApp? lihat urutan; kerja sinkron di startup |
| Splash | `layar_splash.dart:33-49` | animasi 1,5 s lalu menunggu sampai detik ke-4 |
| Penentuan route | `layar_splash.dart:50-85` | cek Auth state setelah timer selesai |

**Rekomendasi:** jalankan penentuan sesi/Firebase paralel dengan animasi minimum (±1–1,5 s);
begitu selesai, navigasi. Pindahkan penjadwalan pengingat ke setelah frame pertama atau
background; jangan jadwalkan ulang tiap resume kecuali tanggal berubah.

## 4. Render & UI Thread

- **Kanvas menulis (HIK-037):** `onPanUpdate` memanggil `setState` di seluruh layar
  (`layar_latihan_menulis.dart:24-35`) → rebuild toolbar, grid, dan pemilih alat setiap
  gerakan jari. `CustomPainter.shouldRepaint` membandingkan list yang sama (mutasi in-place,
  `kanvas_gambar.dart:48-52`) sehingga hasil lukisan bisa tidak ter-repaint; `_GridPainter`
  selalu `false` (`:307`) sehingga tidak ikut tema. **Rekomendasi:** simpan coretan di
  `ValueNotifier`/`ChangeNotifier` dan pakai `RepaintBoundary`; `shouldRepaint` berbasis
  `revision` counter; grid di layer terpisah dengan perbandingan warna.
- **Daftar tanpa builder?** Perlu dicek: apakah layar daftar (kamus 49 item, tabel huruf 92
  per tab) memakai `ListView.builder`/`GridView.builder` atau `Column`/`SingleChildScrollView`.
  Dari pembacaan widget, `KontenGrup` dan tabel memakai grid; verify sebelum mengubah. Tidak
  ada temuan ID khusus untuk ini — masuk audit lanjutan bila terbukti.
- **TTS:** tiga instance engine (`layanan_audio.dart:12`, `layanan_pelafalan.dart`,
  `layar_kamus.dart:16`) → inisialisasi native berat & perilaku berbeda (rate 0.5 vs 0.38).
  Satukan ke satu service singleton, dispose saat app lifecycle pause bila perlu.
- **Audio kana (HIK-015):** semua karakter memutar TTS (tidak ada file aset kana); ini
  latency & kualitas bergantung perangkat.
- **FutureBuilder di build (HIK-039):** `PackageInfo.fromPlatform()` dipanggil tiap rebuild
  layar Tentang; cache di `Future` yang dibuat sekali di `initState`.
- **Stream tanpa dispose (HIK-043):** `AuthProvider` berlangganan `authStateChanges` dan
  tidak membatalkan; bila provider dibuat ulang (mis. test/hot reload), listener menumpuk.

## 5. Payload & Penyimpanan

- **Foto profil base64 (HIK-002):** dokumen `users/{uid}` membawa `photoUrl` data URL
  base64; setiap `getUser` (dan `getUser` dipanggil beberapa kali per layar, HIK-011) dan
  query leaderboard 50 dokumen (HIK-028) ikut mengunduh data ini. Batas dokumen Firestore
  1 MiB berarti foto besar dapat menggagalkan seluruh update (dan error ditelan HIK-003).
  **Rekomendasi:** Firebase Storage + URL pendek, atau hapus fitur.
- **SQLite mati (HIK-004):** dependency `sqflite`/`crypto`/`path` tetap di `pubspec.yaml`
  (ukuran APK & surface maintenance), tidak dipakai.
- **Dependency tak terpakai (HIK-014):** `google_fonts`, `firebase_storage`,
  `tutorial_coach_mark`, dll. menambah ukuran build & risiko supply chain; hapus setelah
  fitur diputuskan.

## 6. Efisiensi Energi & Jaringan

- Tidak ada penanganan offline/connectivity; setiap error ditelan → app tampak jalan tapi
  data tidak tersimpan (HIK-003). Tidak ada indikator loading/retry yang konsisten.
- Penjadwalan notifikasi exact alarm berulang tiap resume (HIK-041) menguras baterai dan
  ditolak di sebagian OEM.
- SRS menulis ke Firestore per jawaban kuis meski tidak pernah dibaca (HIK-042) — biaya
  jaringan & tulis terbanyak saat sesi belajar.
- Riwayat kuis tanpa paginasi (HIK-012) → unduhan berulang seluruh riwayat tiap buka profil
  dan Beranda.

## 7. Rencana Pengukuran (Baseline Sebelum Optimasi)

1. **Firestore usage:** aktifkan/cek billing usage per user journey (login, buka Beranda,
   buka Profil, 1 kuis 10 soal, klaim misi, buka leaderboard). Catat reads/writes/deletes.
2. **Startup:** `flutter run --profile` + DevTools timeline; ukur waktu sampai `TataUtama`
   ter-render (cold/warm start) di perangkat kelas menengah.
3. **Layar berat:** Profil/Progres & Beranda — timeline frame, jumlah query, waktu tunggu
   `Future`.
4. **Kuis:** latensi jawaban (tulis SRS) dan frame build saat umpan balik.
5. **Menulis:** frame jank saat coretan (expect ≤16 ms/frame 60 fps; instrumentasi
   `FrameTiming`).
6. **Leaderboard:** ukuran payload & durasi saat foto base64 ada vs tidak.
7. Tambahkan performance monitoring (Firebase Performance/Sentry) setelah HIK-045 diputuskan.

## 8. Target Perbaikan Terukur

| Metrik | Kondisi kode saat ini | Target setelah perbaikan |
|---|---|---|
| Baca Firestore saat buka Profil | 3–5 read user + 2 scan stats + scan missions/learned/achievements | 1 read user (atau 1 read user + 1 read stats) |
| Baca Firestore saat buka Beranda | Query klaim + read user + range learned + scan stats | Query misi + read user + stats ringkas (≤4 read) |
| Scan riwayat kuis | Tanpa limit | Agregat O(1) atau `limit(20)` + pagination |
| Tulis per kuis 10 soal | 10 transaksi SRS + history + progress (+klaim) | 1 batch submit + optimal 1–2 write |
| Cold start ke layar utama | ≥4 detik (splash) | ≤1,5–2 detik setelah sesi siap |
| Ukuran dokumen user | Bisa ratusan KB (foto base64) | <10 KB (URL Storage) |
| Payload leaderboard 50 user | Seluruh field termasuk email/foto | Field publik ringkas (`name`, `avatar`, `xp`, `level`) |
| Frame saat menulis | Rebuild seluruh layar tiap pointer move | Hanya layer kanvas yang repaint; ≤16 ms |

## 9. Catatan Prioritas

Perbaikan performa paling berdampak dan murah lebih dulu:
1. **HIK-013** (hapus delay 4 s) dan **HIK-005** (hapus delay 900 ms) — murni UX.
2. **HIK-011/HIK-012** — satu read user + agregat stats; efek besar pada kuota & latensi.
3. **HIK-042** — hapus tulis SRS per jawaban (jika fitur tidak dipakai).
4. **HIK-002/HIK-028** — pindahkan foto & proyeksikan leaderboard (sekaligus keamanan).
5. **HIK-032/HIK-037/HIK-039/HIK-043** — pembersihan resource & render.
6. **HIK-017/HIK-045** — observabilitas agar regresi terdeteksi.
