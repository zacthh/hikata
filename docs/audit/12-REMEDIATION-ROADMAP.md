# 12 — Remediation Roadmap

Peta jalan perbaikan atas **45 temuan** di `03-FINDINGS-REGISTRY.md` (P0=1, P1=6, P2=24,
P3=14; Confirmed=42, Likely=2 [HIK-025, HIK-026], Unverified=1 [HIK-016]). Roadmap ini
adalah rencana; **belum ada kode yang diubah** selama audit.

## 1. Prinsip & Definisi

### 1.1 Skala Effort
| Label | Arti operasional (1 developer) |
|---|---|
| **S** | Perubahan lokal 1–3 file, tanpa migrasi data; ≤ setengah hari |
| **M** | Lintas file/provider/service; butuh test & verifikasi manual; ±1 hari |
| **L** | Menyentuh skema/migrasi data, alur lintas layar, atau banyak test; >1 hari |
| Rentang (S–M, M–L) | Ketergantungan pada keputusan/verifikasi tambahan |

### 1.2 Urutan Gelombang
| Gelombang | Fokus | Jumlah ID |
|---|---|---|
| **W0** | Hotfix rilis & privasi (blocker rilis) | 7 |
| **W1** | Fondasi kepercayaan, auth, error & rules | 8 |
| **W2** | Logika belajar, gamifikasi & efisiensi data | 11 |
| **W3** | UX, tema, i18n, aksesibilitas & notifikasi | 11 |
| **W4** | Tech debt, QA, CI & observability | 8 |
| **Total** | | **45** |

Catatan: pengelompokan ini mendahulukan **risiko rilis & privasi**. Beberapa item W4 bersifat
*enabler* (README, CI, commit test) dan **boleh dimulai paralel sejak awal** tanpa menunggu
W0–W3 selesai. Dependensi antar-ID dijelaskan di tiap gelombang.

### 1.3 Definition of Done (semua gelombang)
1. Semua ID di gelombang lulus acceptance criteria masing-masing.
2. Ada test otomatis baru yang gagal sebelum perbaikan dan lulus sesudahnya (kecuali perubahan
   konfigurasi platform → diverifikasi build/manifest/device).
3. `flutter analyze` tanpa issue baru (target akhir 0), `flutter test` hijau.
4. Perubahan UI disertai screenshot light + dark dan cek lebar 320/360/390/430 untuk layar
   terdampak.
5. Migrasi/backfill data ditulis, diuji di emulator dengan salinan data anonim, dan punya
   rencana rollback.
6. Dokumen terkait (`README`, skema, rules) diperbarui.

## 2. Ringkasan Semua ID per Gelombang

- **W0 (7):** HIK-026, HIK-033, HIK-028, HIK-027, HIK-001, HIK-002, HIK-035
- **W1 (8):** HIK-003, HIK-005, HIK-006, HIK-008, HIK-010, HIK-016, HIK-017, HIK-023
- **W2 (11):** HIK-007, HIK-009, HIK-011, HIK-012, HIK-015, HIK-029, HIK-034, HIK-036,
  HIK-037, HIK-038, HIK-042
- **W3 (11):** HIK-013, HIK-018, HIK-022, HIK-024, HIK-030, HIK-031, HIK-032, HIK-039,
  HIK-040, HIK-041, HIK-021
- **W4 (8):** HIK-004, HIK-014, HIK-019, HIK-020, HIK-025, HIK-043, HIK-044, HIK-045

Total = 7+8+11+11+8 = **45**, tidak ada duplikat/terlewat. Traceability matrix ada di §8.

---

## 3. W0 — Hotfix Rilis & Privasi (7 item)

Tujuan: aplikasi release Android bisa terhubung jaringan, iOS tidak crash saat kamera,
tidak ada PII bocor di papan peringkat, misi hari ini berfungsi, hapus akun benar-benar
menghapus.

| ID | Sev/Conf | Effort | Masalah | Tindakan | Acceptance criteria | Dependensi / risiko |
|---|---|---|---|---|---|---|
| **HIK-026** | P0 / Likely | S | `android/app/src/main/AndroidManifest.xml:1-8` tanpa `INTERNET` | Tambah `<uses-permission android:name="android.permission.INTERNET"/>` di manifest main | Build `apk/appbundle release` sukses; merged manifest release memuat INTERNET; smoke test login+muat data di release | Verifikasi merged manifest release wajib; bisa saja plugin/Firebase lain menambah, tetapi manifest main tetap harus eksplisit |
| **HIK-033** | P1 / Confirmed | S | `ios/Runner/Info.plist` tanpa `NSCameraUsageDescription`/`NSPhotoLibraryUsageDescription`; tanpa entitlement Apple | Tambah usage description terlokalisasi & spesifik; tambah entitlement Sign in with Apple hanya jika fitur Apple diaktifkan (koordinasi HIK-014), jika tidak hapus kode Apple | Build iOS sukses; unggah foto kamera/galeri di device/simulator uji tidak crash; App Review readiness | Butuh macOS/device untuk verifikasi; entitlement butuh Apple Developer account |
| **HIK-028** | P1 / Confirmed | M | `getTopUsersByXp` (`firebase_data_service.dart:82-94`) mengembalikan `doc.data()` penuh berisi email + photoUrl base64 | Buat proyeksi publik `leaderboard/{uid}` (name, avatar, xp, level, updated_at) via Cloud Function/trigger atau client tervalidasi; ubah `getTopUsersByXp` membaca koleksi itu; rules `users` hanya pemilik | Payload leaderboard tidak memuat `email`, `photoUrl`, `uid` sensitif; leaderboard tetap berfungsi; rules test emulator lulus | Berbagi desain dengan HIK-027; butuh HIK-016 rules; migrasi/backfill leaderboard |
| **HIK-027** | P1 / Confirmed | S | `getTopUsersByXp` return map tanpa `uid`; layar baca `user['id']`/`user['email']`/`user['nama']`; user tanpa `xp` hilang dari `orderBy('xp')` | Sertakan `uid`/doc.id; pakai `name` (atau `nama` konsisten); buat dokumen user baru dengan `xp:0, level:1`; backfill field hilang | Highlight user aktif benar; semua user (termasuk baru) muncul; nama tampil; unit test mapping | Backfill `xp=0` untuk dokumen lama; aturan `orderBy('xp')` mengecualikan dokumen tanpa xp |
| **HIK-001** | P1 / Confirmed | S–M | `created_at_str` ISO (`2027-01-01T...`) vs query `$dateStr-00:00:00`..`-23:59:59` → misi lesson tidak pernah selesai | Tambah field `created_date: 'yyyy-MM-dd'` (zona lokal konsisten `todayStr`), tulis saat `markCharacterAsLearned`, backfill data lama dari `created_at`/`created_at_str`; query `isEqualTo` | Unit/emulator: learned hari ini → misi lesson selesai & bisa diklaim; kemarin/besok tidak; data lama ter-backfill | Perlu migrasi/backfill; sensitif timezone (uji pergantian hari lokal) |
| **HIK-002** | P1 / Confirmed | M | Foto base64 di `users/{uid}.photoUrl` (`uploadProfilePicture:50-66`), risiko batas 1 MiB & payload besar | Pindah ke Firebase Storage `users/{uid}/avatar.jpg`, simpan URL pendek; atau hapus fitur unggah foto; bersihkan data URL lama; siapkan Storage rules | Dokumen user <10 KB; unggah gambar 1–2 MB berhasil & URL dapat dimuat; fallback avatar emoji; halaman leaderboard tidak membawa base64 | Butuh HIK-016 Storage rules; migrasi data lama; jangan pakai `updatePhotoURL` data URL |
| **HIK-035** | P1 / Confirmed | M–L | Hapus akun hanya menghapus `users/{uid}`; subkoleksi tertinggal; `currentUser.delete()` catch (`_`) → logout pura-pura sukses | Re-autentikasi sebelum hapus; hapus subkoleksi rekursif (Cloud Function callable atau batched loop), hapus Storage avatar, hapus dokumen user, lalu `currentUser.delete()`; tampilkan error & jangan logout sebagai sukses | Integration test emulator: sesi lama → prompt re-auth; setelah sukses Auth + user + semua subkoleksi + Storage hilang; jika `delete` gagal tampil error & data tidak setengah terhapus | Butuh HIK-016 rules; recursive delete di klien banyak round-trip (Cloud Function lebih andal) |

**Keluar W0:** release build terverifikasi, iOS aman, leaderboard tidak membocorkan PII,
misi lesson & hapus akun benar. Perbaikan HIK-026/033/001/027 bisa paralel; HIK-028 + 002
sebaiknya satu rangkaian dengan HIK-016.

---

## 4. W1 — Fondasi Kepercayaan, Auth, Error & Rules (8 item)

Tujuan: kegagalan tidak lagi disembunyikan, alur auth/akun benar, error boundary, aturan
backend masuk repo & teruji, klaim misi atomik.

| ID | Sev/Conf | Effort | Masalah | Tindakan | Acceptance criteria | Dependensi / risiko |
|---|---|---|---|---|---|---|
| **HIK-003** | P2 / Confirmed | M–L | Semua method `FirebaseDataService` menangkap error → `debugPrint`/default; UI sukses palsu | Ubah kontrak service menjadi `Future<Result<T>>`/melempar typed exception; tangani di provider/UI (snackbar/dialog + retry); bedakan error permanen/sementara; log ke crash reporter | Simulasi error (offline/rules) → UI menampilkan gagal + retry, bukan sukses; `updateName` false saat gagal; test per service | Prasyarat HIK-010/016/031/038 yang andal; lakukan bertahap per service |
| **HIK-005** | P2 / Confirmed | S | `daftar.dart:94-113` delay 900 ms lalu ke LoginScreen padahal sesi aktif | Hapus delay; setelah register sukses `pushAndRemoveUntil` ke `TataUtama`; refresh provider profil/misi | Widget test: submit daftar valid → `TataUtama`; dokumen user dibuat sekali; gagal → pesan error | Perlu fake auth untuk test; jangan hapus validasi form |
| **HIK-006** | P2 / Confirmed | S | Reset password memeriksa `checkEmailExists` lalu pesan berbeda → enumerasi akun | Hapus pengecekan; selalu panggil `sendPasswordResetEmail`; pesan UI seragam; query `users` by email dihapus | Test: email terdaftar/tidak terdaftar → pesan identik; tidak ada query `users` saat reset | Rules `users` tidak perlu list; terkait HIK-016/023 |
| **HIK-008** | P2 / Confirmed | S | `ProfileProvider.clear()` tidak reset `photoUrl` & `unlockedAchievements` | Reset kedua field (atau factory default); unit test; putuskan `prefs.clear()` (hapus preferensi perangkat) terpisah dari state sesi | Unit test `clear()` → semua field kosong/default; logout/ganti akun tidak menampilkan foto/badge lama | Perlu keputusan produk untuk `prefs.clear()` (reset penuh vs logout biasa) |
| **HIK-010** | P2 / Confirmed | M | `claimMission`: `get → set → addXp` transaksi terpisah → XP dobel/hilang | Gabungkan dalam satu `runTransaction` (baca klaim + user, tulis klaim + xp/level) atau pindahkan ke Cloud Function/rules | Emulator: dua klaim paralel → XP hanya +1×; addXp gagal → klaim tidak tersimpan; unit test | Terkait HIK-016/045; jika XP dipindah server, rules `users.xp` tidak boleh client-write |
| **HIK-016** | P2 / Unverified | M | `firebase.json` hanya `flutter`; tidak ada rules/index/`.firebaserc` di repo | Ekspor rules produksi (atau tulis target least-privilege), commit `firestore.rules` + `storage.rules` + `firestore.indexes.json` + blok emulators; rules unit test; deploy via CI; aktifkan App Check/API key restrictions | Rules test emulator lulus (lihat `05-SECURITY.md` §7); `firebase emulators:exec` jalan di CI; deploy rules terdokumentasi | Butuh akses Firebase Console untuk mengekspor rules aktual; jangan deploy langsung sebelum HIK-003 agar UI bisa menampilkan penolakan |
| **HIK-017** | P2 / Confirmed | S | `Firebase.initializeApp` tanpa try/catch; tanpa `FlutterError.onError`/`PlatformDispatcher.onError` | Bungkus init dengan try/catch → layar error ramah + tombol coba lagi; pasang global error handler; arahkan ke crash reporting (HIK-045) | Widget test init gagal → error UI, bukan layar putih/crash; error global tercatat | Terkait HIK-045 |
| **HIK-023** | P2 / Confirmed | M | Validasi `!contains('@')` (`masuk.dart:247`); tanpa verifikasi email; error mentah `e.toString()` | Validator email proper; kirim `sendEmailVerification` (blokir fitur sensitif opsional); map `FirebaseAuthException.code` ke i18n di semua jalur; jangan tampilkan `e.toString()` | Unit validator; widget test error login mengikuti locale; test email verifikasi terkirim | Koordinasi dengan HIK-005/006; email verifikasi butuh template email Auth di console |

**Keluar W1:** kontrak error jelas, auth flow & reset aman, rules ada di repo & teruji,
klaim misi atomik. Jalankan HIK-006/008/005 (S) paralel; HIK-003 dulu sebelum HIK-016
ditegakkan ketat; HIK-016 secara bertahap (observation → enforce).

---

## 5. W2 — Logika Belajar, Gamifikasi & Efisiensi Data (11 item)

Tujuan: aturan main (XP, level, learned, misi, kuis) benar & konsisten, statistik tidak
di-scan berulang, audio berfungsi tanpa ketergantungan TTS, UI reward/kualitas kanvas benar.

| ID | Sev/Conf | Effort | Masalah | Tindakan | Acceptance criteria | Dependensi / risiko |
|---|---|---|---|---|---|---|
| **HIK-007** | P2 / Confirmed | S | Latihan cepat bisa <4 opsi (`data_kuis.dart:90-165`) | Hasilkan 4 opsi unik dengan distractor dari seluruh karakter; jika pool <4 tampilkan pesan minimal; hitung ulang `correctIndex` setelah shuffle | Unit test pool 0..5 → 4 opsi unik atau empty-state jelas; tidak ada soal dengan <4 opsi | Seed random deterministik untuk test |
| **HIK-009** | P2 / Confirmed | S | Misi streak selesai tiap hari jika `currentStreak >= 3` tanpa aktivitas hari ini | Selesaikan hanya bila `last_study_date == today && current_streak >= 3` (atau jadikan sekali) & selaraskan copy misi | Test: streak 5 last_study kemarin → belum; setelah aktivitas hari ini → selesai; streak 2 → belum | Sejalan dengan HIK-011 (fungsi streak murni) |
| **HIK-011** | P2 / Confirmed | M | `getProgress` memanggil streak yang bisa menulis DB; `loadProfileData` membaca user berkali-kali & scan stats 2× | Pisahkan `computeStreak` murni vs `recordStudyActivity`; `getProgress` tanpa write; `loadProfileData` ambil user sekali & turunkan sisanya; hilangkan duplikasi getStats/getStreak | Spy fake service: `getProgress` tidak menulis; `loadProfileData` ≤1 baca user, ≤1 stats; test fungsi streak | Prasyarat HIK-012 (agregat); uji regresi streak timezone |
| **HIK-012** | P2 / Confirmed | M–L | `getQuizStats` `.get()` seluruh `quiz_history`; `getQuizHistory` tanpa limit & mutasi map | Simpan agregat (`total_quizzes`, high per tipe + persentase) di dokumen user/stats yang diupdate transaksi saat kuis selesai; `getQuizHistory` limit 20 + pagination; buat map baru tanpa mutasi | Seed 500 riwayat → stats O(1); history maks 20 + halaman berikutnya; map input tidak berubah; migrasi/backfill hitung ulang dari riwayat | Migrasi data; terkait HIK-036 (high score perlu total/persentase) |
| **HIK-015** | P2 / Confirmed | S–M | Audio kana selalu TTS (`layanan_audio.dart:64-102`), aset hanya 3 wav | Coba file aset dulu, fallback TTS; tambah aset kana bila tersedia; perbaiki `effectiveAudioPath`; unit test pemilihan jalur | Test: path karakter dengan file → player; tanpa file → TTS; SFX tetap lewat player SFX | Butuh aset audio bila ingin suara asli; lisensi konten |
| **HIK-029** | P2 / Confirmed | S | Tab level tidak refresh setelah unlock (`layar_hiragana.dart:33,43-47,243-250`, katakana sama) | Muat ulang `_unlockedLevels` saat lulus / `onGoToNextLevel`; atau simpan di `ProfileProvider` & rebuild via watch | Widget test: lulus kuis level 1 → tab level 2 terbuka tanpa keluar layar; gagal <80% tetap terkunci | Test butuh hasil kuis mock + provider |
| **HIK-034** | P2 / Confirmed | M | Tap kartu langsung menandai learned + XP + syarat kuis + misi lesson | Pisahkan `viewed` vs `learned`; learned via aksi eksplisit atau setelah kuis benar; batasi XP untuk learned baru; sesuaikan syarat kuis & misi; rencanakan migrasi data learned lama | Widget/unit test: tap kartu tidak menambah learned/XP; aksi eksplisit/kuis benar menambah; data lama tidak turun drastis (flag/legacy) | Keputusan produk + migrasi; koordinasi HIK-001 & copy misi |
| **HIK-036** | P2 / Confirmed | S | High score membandingkan `score` mentah lintas `total` | Bandingkan persentase (`score/total`), simpan pasangan terbaik; migrasi/recompute dari history | Unit test 9/10 > 10/20; data lama dihitung ulang | Bagian dari HIK-012 agregat |
| **HIK-037** | P2 / Confirmed | S–M | Kanvas menulis: `shouldRepaint` list dimutasi; `setState` per update; grid `false`; tanpa selesai | Salin list / revision counter; bandingkan `lineColor` grid; `RepaintBoundary`/listener agar tidak rebuild halaman; tambah tombol selesai/penilaian sederhana | Sapuan menambah coretan & repaint; grid ikut tema; frame drop terukur turun; tombol selesai berfungsi | Test golden untuk painter sulit; gunakan widget test repaint counter |
| **HIK-038** | P2 / Confirmed | S | Panduan aksara: warna hardcode/dark rusak; selesai otomatis saat sheet ditutup; banner +5 vs +20 | Pakai token tema; tombol "Tandai selesai" eksplisit; jangan auto-complete di `.then`; selaraskan copy reward dengan `XpRules` | Widget test: buka-tutup sheet tidak menyelesaikan; tombol tandai menambah +20; golden dark mode benar | Koordinasi HIK-030 (satu `XpRules`), HIK-024 |
| **HIK-042** | P3 / Confirmed | S (hapus) / M (implementasi) | `updateSrsStat` transaksi tulis per jawaban, `getSrsStats` tak pernah dipakai layar | Putuskan: hapus `srs_stats` + pemanggilan (`layar_kuis.dart:143`), atau implementasikan review SRS dan batch tulis per kuis | Tidak ada transaksi tulis per jawaban; test/usage meter membuktikan penurunan write; jika diimplementasikan ada UI yang membaca | Keputusan produk; hapus koleksi lama bila perlu |

**Keluar W2:** misi & reward konsisten, statistik O(1), belajar tidak "gratis", audio & kanvas
berfungsi, panduan aksara jujur. Kerjakan HIK-007/009/029/036/038 paralel (S); HIK-011/012
bersama sebagai satu paket data; putuskan HIK-034/042 lebih awal karena menyentuh produk.

---

## 6. W3 — UX, Tema, i18n, Aksesibilitas & Notifikasi (11 item)

Tujuan: UI konsisten light/dark, teks i18n & reward benar, keyboard/tap target aksesibel,
notifikasi dapat diandalkan, pengalaman pertama cepat.

| ID | Sev/Conf | Effort | Masalah | Tindakan | Acceptance criteria | Dependensi / risiko |
|---|---|---|---|---|---|---|
| **HIK-013** | P2 / Confirmed | S | Splash menunggu 4 detik tetap (`layar_splash.dart:49`) | Jalankan penentuan route paralel dengan animasi minimum (±1–1,5 dtk); hapus `Timer(4s)` | Cold start ke layar utama ≤1,5–2 dtk setelah inisialisasi siap; splash tetap halus | Ukur time-to-first-frame sebelum/sesudah |
| **HIK-018** | P3 / Confirmed | M | String hardcoded di banyak file (`dasbor_belajar.dart:421`, hiragana/katakana XP, kamus tooltip, papan peringkat Level, pengalaman email, notifikasi, dll.) | Pindahkan semua literal UI ke `slang.yaml` + `context.t`; grep sisa literal; perbaiki copy reward sekalian | Locale `en` tidak menampilkan string Indonesia dari daftar; test/grep CI; semua key ada di `slang` | Koordinasi HIK-030/038/040 |
| **HIK-022** | P2 / Confirmed | S | Reset sandi: `resizeToAvoidBottomInset: false`, `Spacer` non-scroll, warna hardcode | Aktifkan resize + `SingleChildScrollView`/`LayoutBuilder`/`SafeArea`; ganti warna ke token `context.hiKata` | Widget test 320×568 + keyboard terbuka: field & tombol terlihat & bisa submit; golden dark | — |
| **HIK-024** | P2 / Confirmed | S–M | `AppThemes.light` tanpa `textTheme`; `backgroundGradient` dua warna identik; `cardGradient` putih; dualisme `AppColors` vs `HiKataColors` | Jadikan `HiKataColors` satu-satunya sumber warna; lengkapi `textTheme` light+dark dengan Poppins; perbaiki gradient/card token; hapus `AppColors` atau petakan | Golden light+dark untuk 11 layar utama lulus; tidak ada `Colors.white`/`AppColors` hardcode di layar utama; `textTheme` terpasang di kedua mode | Menyentuh banyak layar; lakukan sebelum HIK-021/038 |
| **HIK-030** | P3 / Confirmed | S | Label "+10 XP" di header Hiragana/Katakana vs aktual +5 (`layanan_progres.dart:188`) | Buat satu `XpRules` (reward per aksi), gunakan di logika & label; ubah label menjadi +5 (atau ubah reward sesuai keputusan) | Label header = nilai aktual di test; semua label reward memakai `XpRules`; termasuk banner panduan +5/+20 (HIK-038) | Satu paket dengan HIK-038/025 |
| **HIK-031** | P2 / Confirmed | S–M | Ulasan: `launchUrl` diabaikan → fake success; email hardcode Indonesia; `review_tag` menyimpan label terjemahan; `context.t` sebelum await; `setState` tanpa `mounted` | Cek hasil launch; simpan & tampilkan sukses hanya jika benar-benar terkirim; tawarkan salin email; i18n subjek/body; simpan key tag stabil; guard `mounted` | Widget test: launch gagal → tidak ada dialog sukses; locale berubah → tag konsisten; tidak ada exception setelah dispose | Butuh mocking `url_launcher`/`shared_preferences` |
| **HIK-032** | P2 / Confirmed | S | Kamus membuat `FlutterTts` ketiga, tooltip hardcode, pencarian `contains` sederhana, dispose hanya `stop()` | Gunakan `PronunciationService`; i18n tooltip; normalisasi query (trim/lowercase/macron opsional) + debounce; dispose benar; cek ejaan "Sapa'an" | Hanya satu engine TTS di seluruh app; tooltip mengikuti locale; pencarian "sapa" menemukan "Sapa'an" dll.; unit test filter | Bergantung HIK-015/032 singleton TTS; jangan turunkan fitur audio |
| **HIK-039** | P3 / Confirmed | S | `FutureBuilder(PackageInfo.fromPlatform())` di `build`; tombol back 38×38; ikon 36×36; font 12 px | Pindahkan pemanggilan PackageInfo ke `initState`/cache future; perbesar target ≥44; font ≥13 | Unit/widget: PackageInfo dipanggil sekali; ukuran tombol ≥44; golden | — |
| **HIK-040** | P3 / Confirmed | S | Nama aplikasi beda: Android "HI Kata", iOS "Hikata", README `# hikata`, package `ppkd_b6` | Tetapkan satu nama tampilan ("HI Kata"), seragamkan label Android, `CFBundleDisplayName`, teks/email, README; rename package dalam PR terpisah bila perlu | Cek string/nama di build Android/iOS/README konsisten; test grep | Nama app tidak bisa berubah otomatis saat install update? nama launcher mengikuti label baru |
| **HIK-041** | P3 / Confirmed | M | Notifikasi: `Asia/Jakarta` hardcode, exact alarm tanpa cek izin, `cancelAll` hanya id 101, reschedule tiap resume | Gunakan timezone perangkat; cek izin exact alarm atau mode inexact; batalkan semua id relevan (`cancelAll()`); jadwalkan saat event yang tepat (bukan tiap resume); sediakan opt-out | Unit/widget: zona mengikuti perangkat; toggle pengingat mematikan semua; tidak ada double schedule setelah resume; notifikasi tampil di device uji | Uji di perangkat/OEM; kebijakan Play untuk `USE_EXACT_ALARM` |
| **HIK-021** | P3 / Confirmed | M–L | Font 9–12 px, tombol <44 px, `GestureDetector` tanpa Material/semantics | Naikkan font minimum 13 px; target sentuh ≥44×44; ganti `GestureDetector` ke `InkWell`/`IconButton` + `Semantics`; uji text scale | Widget/golden: tidak ada `fontSize <13`; semua target ≥44; Semantics label ada; text scale 1.3–2.0 tidak overflow | Lakukan setelah HIK-024 (token tema) dan HIK-018 (i18n) agar tidak dobel edit |

**Keluar W3:** UI konsisten di dark/light, copy benar, aksesibel, notifikasi andal. Quick wins
HIK-013/030/039/040/022/032 bisa dimulai lebih awal; HIK-024 sebelum HIK-021; HIK-018
menyertakan copy reward (HIK-030).

---

## 7. W4 — Tech Debt, QA, CI & Observability (8 item)

Tujuan: repo bersih & reproducible, dependency & kode mati hilang, aturan XP tunggal, CI
menjaga regresi, crash/performance terpantau. **Beberapa item (README, CI, commit test)
sengaja boleh dimulai paralel sejak W0.**

| ID | Sev/Conf | Effort | Masalah | Tindakan | Acceptance criteria | Dependensi / risiko |
|---|---|---|---|---|---|---|
| **HIK-004** | P2 / Confirmed | S | `database_helper.dart` SQLite mati + SHA-256 tanpa salt + tabel duplikat | Pastikan tidak ada impor; hapus file + `sqflite`, `crypto`, `path`; pindahkan kembali jika fitur offline direncanakan dengan desain aman | Grep tidak ada referensi; `flutter analyze`/test hijau; dependency hilang dari `pubspec` | Pastikan tidak ada import tersembunyi di test/tool |
| **HIK-014** | P2 / Confirmed | S–M | Kode Google/Apple tidak terjangkau UI; dependency `firebase_storage`, `google_fonts`, `tutorial_coach_mark`, dll. tak terpakai; font `Henny_Penny` | Putuskan fitur: hapus kode+dependency Google/Apple (kecuali diaktifkan penuh dengan entitlement), atau bangun UI+entitlement; hapus dependency/aset tak terpakai (kecuali `firebase_storage` dipakai HIK-002) | `pubspec.yaml` hanya dependency terpakai; grep import mati nol; ukuran build menyusut (ukur) | Koordinasi HIK-033 (entitlement) & HIK-002 (Storage); jangan hapus sebelum HIK-002 selesai |
| **HIK-019** | P3 / Confirmed | S | Helper tes notifikasi di `lib/layanan/layanan_notifikasi.dart:195-243` | Pindahkan ke `test/`/`tool/` atau buat dev-only (tidak masuk build release) | Kode produksi tanpa helper tes; helper tersedia untuk dev; grep memastikan | — |
| **HIK-020** | P3 / Confirmed | S–M | README template; artefak root ter-track (audit strings 908 KB, dll.); `test/` untracked; tanpa CI | Tulis README nyata; hapus/pindahkan artefak root & laporan build dari git; commit test berguna, hapus/rename probe; tambah CI (analyze, test, build, manifest check, codegen check); tambah `.gitignore` yang tepat | Clone bersih: README bisa diikuti; CI hijau; `git ls-files` tanpa artefak; `test/` tracked; tidak ada probe `_probe*` | Hapus file ter-track butuh persetujuan pemilik; jangan commit perubahan Android user yang belum disetujui |
| **HIK-025** | P3 / Likely | S | Dua formula level (hidup 100/200/300 vs dead 100/250/500/1000) | Tetapkan satu `LevelCalculator` + unit test tabel; hapus dead code (HIK-004) & dokumentasikan di README/skema | Satu sumber formula; unit test 0/99/100/200/300/...; dokumentasi sinkron | Jika mengubah formula hidup → migrasi level pengguna lama |
| **HIK-043** | P3 / Confirmed | S | `authStateChanges.listen` di `AuthProvider` tanpa menyimpan/cancel subscription | Simpan `StreamSubscription` dan `cancel()` di `dispose()`; unit test dispose | Test: dispose → subscription dibatalkan; tidak ada update setelah dispose | Provider saat ini dibuat sekali; tetap perbaiki untuk hot reload/test |
| **HIK-044** | P3 / Confirmed | M | 61 import `material.dart` deprecated (`material_ui`) + 2 warning test; total 89 issue analyzer | Migrasi import; bereskan warning `_probeC_test.dart`; bersihkan info; aktifkan `flutter analyze --fatal-infos` di CI | `flutter analyze` 0 issue; CI gagal jika ada issue baru | Bisa bertahap; jangan campur dengan perubahan besar lain |
| **HIK-045** | P3 / Confirmed | M | Tidak ada crash reporting/analytics/performance; error hanya `debugPrint` | Tambahkan Crashlytics/Sentry (non-fatal) dengan redaksi PII; analytics event minimal (tanpa email/nama); performance trace startup/layar setelah HIK-013; dokumentasikan | Error produksi terlihat di dashboard; tidak ada PII terkirim; smoke test init; biaya/data policy disetujui | Butuh akun/layanan & kebijakan privasi; lakukan setelah HIK-003 |

**Keluar W4:** repo bersih & terdokumentasi, CI menjaga kualitas, observability aktif,
kode mati & dependency hilang.

---

## 8. Traceability Matrix (45 ID → Gelombang)

| ID | Gelombang | ID | Gelombang | ID | Gelombang |
|---|---|---|---|---|---|
| HIK-001 | W0 | HIK-016 | W1 | HIK-031 | W3 |
| HIK-002 | W0 | HIK-017 | W1 | HIK-032 | W3 |
| HIK-003 | W1 | HIK-018 | W3 | HIK-033 | W0 |
| HIK-004 | W4 | HIK-019 | W4 | HIK-034 | W2 |
| HIK-005 | W1 | HIK-020 | W4 | HIK-035 | W0 |
| HIK-006 | W1 | HIK-021 | W3 | HIK-036 | W2 |
| HIK-007 | W2 | HIK-022 | W3 | HIK-037 | W2 |
| HIK-008 | W1 | HIK-023 | W1 | HIK-038 | W2 |
| HIK-009 | W2 | HIK-024 | W3 | HIK-039 | W3 |
| HIK-010 | W1 | HIK-025 | W4 | HIK-040 | W3 |
| HIK-011 | W2 | HIK-026 | W0 | HIK-041 | W3 |
| HIK-012 | W2 | HIK-027 | W0 | HIK-042 | W2 |
| HIK-013 | W3 | HIK-028 | W0 | HIK-043 | W4 |
| HIK-014 | W4 | HIK-029 | W2 | HIK-044 | W4 |
| HIK-015 | W2 | HIK-030 | W3 | HIK-045 | W4 |

Verifikasi: 45 ID unik; W0=7, W1=8, W2=11, W3=11, W4=8.

## 9. Urutan Eksekusi yang Disarankan (Paralel)

```text
Minggu 1 (paralel):
  Track A: HIK-026 -> HIK-033 -> HIK-035 -> HIK-001
  Track B: HIK-028 -> HIK-027 -> HIK-002 (+ HIK-016 rules awal)
  Track C (enabler): HIK-020 README/CI -> commit test -> HIK-019 -> HIK-004
Minggu 2:
  Track A: HIK-003 -> HIK-017 -> HIK-045
  Track B: HIK-016 rules + emulator + HIK-010 atomic + HIK-006/005/023/008
  Track C: HIK-044 analyzer bersih -> HIK-025 XpRules
Minggu 3-4:
  Track A: HIK-011 + HIK-012 (+ HIK-036) agregat & baca
  Track B: HIK-007, HIK-009, HIK-029, HIK-034, HIK-042
  Track C: HIK-015, HIK-037, HIK-038 (+ HIK-030)
Minggu 5:
  Track A: HIK-024 tema -> HIK-021 aksesibilitas -> HIK-018 i18n
  Track B: HIK-031, HIK-032, HIK-022, HIK-013, HIK-039, HIK-040, HIK-041
  Track C: HIK-014 cleanup dependency setelah keputusan HIK-002/033
```

(Estimasi kalender bersifat indikatif untuk satu tim kecil; sesuaikan dengan kapasitas.)

## 10. Kriteria Rilis Pasca-Remediasi

- [ ] Semua ID W0 selesai & terverifikasi build release Android + device iOS.
- [ ] Semua ID W1 selesai: error tidak lagi ditelan, rules Firestore/Storage ter-test,
      auth/reset/daftar/hapus akun sesuai.
- [ ] W2–W4 selesai atau ada keputusan eksplisit untuk menunda (mis. HIK-042 dihapus vs
      diimplementasikan, HIK-034 strategi migrasi learned).
- [ ] `flutter analyze` 0 issue; `flutter test` semua lulus; CI hijau; coverage terukur.
- [ ] Golden light/dark + lebar 320/360/390/430 lulus; font ≥13 px; target ≥44 px.
- [ ] `firestore.rules` + `storage.rules` + indeks ada di repo; rules test lulus; deploy
      terdokumentasi.
- [ ] Crash reporting & performance monitoring aktif tanpa PII.
- [ ] README/CONTRIBUTING/skema/signing terbarui; tidak ada artefak root ter-track.
- [ ] Smoke test perangkat: login, register, hapus akun, belajar, kuis, klaim misi,
      leaderboard, unggah foto, notifikasi, dark mode, locale `en`.

## 11. Risiko & Catatan Terbuka

1. **HIK-016 (Unverified):** isi rules produksi tidak diketahui sampai diekspor/diperiksa
   pemilik; target rules di `05-SECURITY.md` adalah sketsa yang wajib diuji di emulator.
2. **HIK-026 (Likely):** dampak release belum dibuktikan dengan build release nyata; build
   pertama setelah menambah `INTERNET` wajib memeriksa merged manifest.
3. **HIK-025 (Likely):** formula hidup vs mati; memilih formula baru berarti migrasi level
   pengguna.
4. **Migrasi data:** HIK-001 (`created_date`), HIK-002 (Storage/URL), HIK-012 (agregat),
   HIK-027 (backfill `xp`), HIK-028 (`leaderboard/{uid}`), HIK-034 (learned), HIK-035
   (hapus subkoleksi), HIK-036 (recompute rekor), HIK-025 (level) membutuhkan backfill/uji
   emulator sebelum produksi; siapkan backup/ekspor dan rollback.
5. **iOS:** verifikasi HIK-033/014 butuh macOS/device; tidak bisa dilakukan di Windows.
6. **Keputusan produk yang harus diambil pemilik:** nasib login Google/Apple (HIK-014),
   fitur unggah foto (HIK-002), SRS (HIK-042), learned berbasis tap (HIK-034), `prefs.clear()`
   saat logout (terkait HIK-008), dan kebijakan retensi data (HIK-035).
7. **Audit ini tidak mengubah kode**; semua perbaikan harus melalui PR terpisah dengan test
   dan persetujuan pemilik. Perubahan user yang sudah ada di working tree tidak disentuh.
