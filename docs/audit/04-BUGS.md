# 04 — Bugs Fungsional & Logika Bisnis

Dokumen ini memperdalam temuan yang berdampak pada perilaku aplikasi: alur auth, misi,
gamifikasi, kuis, progres, layar, dan platform. Semua ID merujuk ke
[`03-FINDINGS-REGISTRY.md`](03-FINDINGS-REGISTRY.md) (sumber kebenaran severity/confidence).
Tidak ada kode yang diubah selama audit.

## 1. Peta Bug per Area

| Area | ID terkait | Dampak utama |
|---|---|---|
| Auth, akun & sesi | HIK-005, 006, 008, 023, 035 | Register → login ulang, enumeration, state akun lama bocor, hapus akun tidak tuntas |
| Misi & gamifikasi | HIK-001, 009, 010, 025, 030, 034, 036 | Misi mati/otomatis, XP dobel/hilang, learned semu, label XP salah |
| Kuis & progres | HIK-007, 011, 012, 029, 036, 042 | Opsi <4, write saat read, unlock tidak muncul, SRS write-only |
| Layar & fitur | HIK-013, 015, 022, 031, 032, 037, 038, 041 | Splash lambat, audio/TTS, fake success, dark mode rusak, notifikasi salah |
| Keandalan & platform | HIK-003, 017, 026, 033, 040 | Error ditelan, crash potensial, release Android tanpa INTERNET, iOS crash |

## 2. Auth, Akun & Sesi

### HIK-005 — Register sukses malah diarahkan ke Login (P2)
- **Alur sekarang:** `daftar.dart:94-113` memanggil `authProv.register(...)`, menunggu
  `Future.delayed(900 ms)`, lalu `Navigator.pushReplacement(LoginScreen())`.
  `AuthProvider.register` (`provider_autentikasi.dart:38-56`) memakai
  `createUserWithEmailAndPassword` yang **langsung membuat sesi login** di Firebase Auth.
- **Dampak:** pengguna baru dipaksa mengisi form login lagi walau sesi sudah aktif; saat
  aplikasi dibuka ulang langsung masuk ke `TataUtama` (perilaku tak terduga). Delay 900 ms
  juga menambah waktu tunggu tanpa fungsi.
- **Perbaikan yang diinginkan:** setelah register sukses, arahkan ke `TataUtama` dengan
  `pushAndRemoveUntil`; panggil refresh `ProfileProvider` dan `MissionProvider.loadMissions()`;
  pastikan dokumen `users/{uid}` sudah terbentuk sebelum navigasi.
- **Test:** widget test submit form daftar valid → berada di `TataUtama`,
  `FirebaseAuth.currentUser != null`; kasus gagal menampilkan pesan error.

### HIK-006 — Reset password membocorkan keberadaan akun (P2)
- `FirebaseAuthService.checkEmailExists` (`firebase_auth_service.dart:148-160`) melakukan
  query `users.where('email', isEqualTo: email).limit(1)`.
- `AuthProvider.resetPassword` (`provider_autentikasi.dart:112-136`) memilih pesan berbeda
  untuk email terdaftar vs tidak terdaftar.
- **Dampak:** account enumeration; query lintas koleksi `users` juga menambah kebutuhan izin
  baca yang berisiko bila rules longgar (lihat `05-SECURITY.md`).
- **Perbaikan:** selalu panggil `sendPasswordResetEmail`, tampilkan pesan sukses generik yang
  sama, hapus `checkEmailExists` dari alur reset.

### HIK-023 — Validasi email lemah, tanpa verifikasi, error mentah (P2)
- Validasi hanya `!value.contains('@')` (`masuk.dart:247`) → `a@` lolos.
- Tidak ada pemanggilan `sendEmailVerification` / cek `emailVerified` di `lib/`.
- `AuthProvider` memetakan error ke `e.toString().replaceAll('Exception: ', '')`
  (`provider_autentikasi.dart:52,70,88,106,132`) padahal `FirebaseAuthService` sudah punya
  `_handleAuthException` untuk sebagian kode (`firebase_auth_service.dart:175-190`).
- **Dampak:** email tidak valid/terverifikasi dapat membuat akun; pesan error teknis
  berbahasa Inggris muncul di UI ID/EN.
- **Perbaikan:** validator email yang benar, map `FirebaseAuthException.code` ke i18n,
  kirim verifikasi (opsional blokir fitur sensitif), jangan tampilkan `e.toString()`.

### HIK-035 — Hapus akun tidak tuntas; kegagalan Auth ditelan (P1)
- `layar_profil.dart:521-557`: `deleteUser(userId)` → `prefs.clear()` →
  `FirebaseAuth.instance.currentUser?.delete()` di dalam `try/catch (_) { await authProv.logout(); }`
  → navigasi ke `LoginScreen`.
- `FirebaseDataService.deleteUser` (`firebase_data_service.dart:68-76`) hanya menghapus
  dokumen `users/{uid}`. Subkoleksi `quiz_history`, `learned_characters`, `claimed_missions`,
  `srs_stats`, `achievements` tidak dihapus.
- **Dampak:**
  1. Data pribadi (riwayat kuis, karakter dipelajari, klaim misi, statistik SRS) tertinggal
     permanen meski pengguna mengira akun terhapus.
  2. Bila `delete()` gagal (Firebase mewajibkan login terbaru/re-auth untuk operasi sensitif),
     akun Auth tetap ada tetapi dokumen profilnya sudah hilang; login berikutnya tidak bisa
     memulihkan data dan user dianggap "berhasil hapus" palsu.
  3. Tidak ada umpan balik error ke pengguna.
- **Perbaikan:** minta re-autentikasi (`reauthenticateWithCredential`) **sebelum** menghapus;
  hapus seluruh subkoleksi (recursive delete via callable/Cloud Function atau batched loop),
  hapus dokumen user, lalu `currentUser.delete()`; tampilkan error bila gagal; jangan jadikan
  logout sebagai fallback sukses. Bila foto pindah ke Storage (HIK-002), hapus juga objeknya.
- **Test:** integration test emulator dengan sesi lama → muncul alur re-auth; setelah sukses
  seluruh dokumen & subkoleksi hilang; exception tidak ditelan.

### HIK-008 — `ProfileProvider.clear()` tidak reset `photoUrl` & `unlockedAchievements` (P2)
- `provider_profil.dart:246-270` mereset banyak field satu per satu, tetapi `photoUrl`
  (deklarasi `:12`) dan `unlockedAchievements` (`:31`) tidak di-reset.
- **Dampak:** setelah logout/ganti akun, foto dan badge pengguna sebelumnya masih tampil
  sampai `loadProfileData()` selesai — atau selamanya jika pemuatan gagal. Kebocoran tampilan
  data antar akun.
- **Catatan terkait (tanpa ID terpisah):** logout di `layar_profil.dart:454-466` memanggil
  `prefs.clear()` yang juga menghapus preferensi bahasa/tema/onboarding milik perangkat.
  Perilaku ini perlu diputuskan secara produk: reset sesi user vs reset preferensi global.
- **Perbaikan:** reset `photoUrl = null; unlockedAchievements = [];` (atau buat factory
  default); pisahkan penghapusan key sesi user dari preferensi perangkat saat logout.

## 3. Misi Harian & Gamifikasi

### HIK-001 — Misi "lesson" tidak pernah selesai (P1)
- Penulis: `firebase_data_service.dart:277-299` menyimpan `created_at_str =
  DateTime.now().toIso8601String()` (contoh `2027-01-01T14:05:00.000`).
- Pembaca: `hasLearnedCharacterOn` (`:332-346`) memakai batas
  `isGreaterThanOrEqualTo: '$dateStr-00:00:00'` dan `isLessThanOrEqualTo: '$dateStr-23:59:59'`.
- **Analisis akar masalah:** setelah tanggal ada `T` (0x54) pada nilai tersimpan, sedangkan
  batas atas memakai `-` (0x2D). Secara leksikografis `YYYY-MM-DDT…` > `YYYY-MM-DD-23:59:59`,
  sehingga rentang tidak pernah cocok dan query selalu kosong.
- **Dampak:** misi harian pertama (`isLessonDone`, `provider_misi.dart:74-75`) tidak pernah
  completed/claimable; pengguna melihat progres 0 meski sudah belajar karakter baru.
- **Perbaikan:** simpan field tanggal terpisah `created_date: 'yyyy-MM-dd'` (dan backfill data
  lama) lalu query `isEqualTo`; atau gunakan `Timestamp` dengan rentang
  `[startOfDay, endOfDay)` dan timezone lokal yang konsisten dengan `todayStr` di provider.
  Perbaiki juga `created_at_str` agar konsisten.
- **Test:** fake Firestore dengan dokumen hari ini/kemarin/besok → hanya hari ini `true`;
  widget test misi lesson completed setelah aksi belajar.

### HIK-009 — Misi streak otomatis terpenuhi tiap hari setelah streak ≥ 3 (P2)
- `provider_misi.dart:93-95` memakai `isStreakDone = currentStreak >= 3` tanpa memeriksa
  aktivitas hari ini; `:117-125` menampilkan progress `currentStreak / 3`.
- **Dampak:** setelah mencapai streak 3 sekali, misi "jaga streak" selesai setiap hari tanpa
  belajar — XP 20/hari gratis, makna misi hilang.
- **Perbaikan:** selesaikan misi hanya bila `last_study_date == today && current_streak >= 3`
  (atau jadikan pencapaian sekali), lalu sinkronkan teks misi di i18n.
- **Test:** streak 5 dengan `last_study_date` kemarin → belum selesai; setelah aktivitas hari
  ini → selesai; streak 2 → belum.

### HIK-010 — `claimMission` tidak atomik (P2)
- `firebase_data_service.dart:352-384`: `docRef.get()` → jika belum ada → `docRef.set(...)` →
  `await addXp(uid, xpReward)`; `addXp` (`:96-122`) adalah transaksi terpisah.
- **Dampak:** dua klaim paralel bisa sama-sama melihat "belum ada" → `set` saling timpa tetapi
  `addXp` terpanggil dua kali (XP dobel). Sebaliknya jika `addXp` gagal, klaim tercatat tetapi
  XP tidak masuk.
- **Perbaikan:** satu `runTransaction`: baca dokumen klaim dan dokumen user sekaligus; jika
  klaim belum ada, tulis klaim dan update `xp/level` dalam transaksi yang sama (atau
  `create()` yang gagal saat sudah ada, dikombinasikan dengan update XP di transaksi yang sama).
- **Test:** dua klaim paralel via emulator → XP hanya bertambah sekali; simulasi addXp gagal
  → dokumen klaim tidak tersimpan.

### HIK-034 — Karakter dianggap "learned" hanya karena kartu di-tap (P2)
- `widget/belajar/konten_grup.dart:222-234`: `KartuHuruf.onTap` langsung memanggil
  `PronunciationService.speak`, `await ProgressService.markCharacterAsLearned`, reload, lalu
  membuka sheet detail.
- `layanan_progres.dart:165-191`: insert `learned_characters`, hitung ulang persen,
  `addXp(uid, 5)`; `:239-246` kuis grup siap jika semua karakter sudah learned;
  `provider_misi.dart:74-75` memakai data yang sama untuk misi lesson.
- **Dampak:** sekali tap untuk mendengar/lihat detail langsung menaikkan progres, memberi
  +5 XP, dan memenuhi syarat kuis/misi; persentase belajar tidak mencerminkan penguasaan.
- **Perbaikan:** pisahkan `viewed` vs `learned`; tandai learned lewat tombol eksplisit
  ("Saya sudah hafal") di sheet atau setelah kuis/flashcard lulus; batasi XP untuk learned
  baru; sesuaikan syarat kuis dan teks misi. Perhitungkan migrasi data `learned_characters`
  lama (flag baru) agar progres pengguna lama tidak turun tiba-tiba.

### HIK-029 — Unlock level tidak tercermin di UI (P2)
- `layar_hasil_kuis.dart:58-81` memanggil `profileProv.refresh()` setelah
  `handleQuizSubmission`; `layanan_progres.dart:80-94` memperbarui `hiragana_level` /
  `katakana_level`.
- `layar_hiragana.dart:33,43-47` hanya memuat `_loadUnlockedLevels` di `initState`;
  `:243-250` `onGoToNextLevel` hanya `_tabController.animateTo(levelIndex + 1)`. Pola sama di
  `layar_katakana.dart:25,34,43-46,238-242`.
- **Dampak:** setelah lulus kuis level dan menekan lanjut, tab level berikutnya masih
  menampilkan `TampilanLevelTerkunci`; pengguna harus keluar-masuk layar.
- **Perbaikan:** panggil `_loadUnlockedLevels()` sebelum/sambil `animateTo`, atau simpan
  `unlockedHiraganaLevels/unlockedKatakanaLevels` di `ProfileProvider` dan rebuild via
  `context.watch`; pastikan hasil `Navigator.push` memicu reload.
- **Test:** widget test lulus kuis level 1 → tab level 2 tidak terkunci tanpa restart layar;
  gagal (<80%) tetap terkunci.

### HIK-030 / HIK-025 / HIK-036 — Aturan reward & rekor
- **HIK-030 (P3):** header `layar_hiragana.dart:139` dan `layar_katakana.dart:137` menulis
  `"+10 XP"`, padahal `layanan_progres.dart:188` memberi `addXp(uid, 5)` per karakter baru.
  Satukan aturan reward di satu konstanta (`XpRules`) dan pakai di teks + aksi.
- **HIK-025 (P3, Likely):** kode hidup `firebase_data_service.dart:96-122` memakai ambang
  kumulatif `100, 200, 300, …` (`while (newXp >= newLevel * 100)`), sedangkan dead code
  `database_helper.dart:310-315` memakai `100/250/500/1000`. Tetapkan satu formula resmi
  (mis. `LevelCalculator`) + unit test (0→1, 99→1, 100→2, 200→3, 300→4) dan hapus dead code.
- **HIK-036 (P3):** `firebase_data_service.dart:189-212` menyimpan "skor tertinggi" dengan
  membandingkan skor mentah lintas jumlah soal (`score > overallHigh`) tanpa `score / total`
  atau `total`. Rekor 10/20 dianggap lebih tinggi dari 9/10. Bandingkan persentase, simpan
  pasangan `score,total`, dan migrasikan/recompute data lama.

## 4. Kuis, Progres & Statistik

### HIK-007 — Latihan cepat bisa punya <4 opsi (bahkan 1) (P2)
- `data_kuis.dart:90-165`: `generateQuickPractice`/`generateLevelQuiz` membangun opsi dari
  `learnedCharacters` yang tersedia; `_buildQuestions` mengambil maksimal 3 `wrongOptions` dari
  pool tanpa syarat panjang. Jika `pool.length < 4`, opsi yang dihasilkan bisa hanya 1–3.
- **Dampak:** kuis terlalu mudah/aneh, layout tombol jawaban rusak, validitas skor turun.
- **Perbaikan:** selalu hasilkan 4 opsi unik; ambil distractor dari seluruh `allTableChars`
  (bukan hanya learned); jika pool total < 4, tampilkan pesan "belajar minimal 4 huruf dulu"
  atau ubah jadi bentuk biner yang jelas. Uji `learnedCount = 0..5`, pastikan tidak ada
  duplikat romaji/arti dan `correctIndex` dihitung ulang setelah shuffle.

### HIK-011 — Baca progres menulis ke DB & membaca user berkali-kali (P2)
- `layanan_progres.dart:13-44`: `getProgress` memanggil `getQuizStats` lalu
  `getAndUpdateStreak()` tanpa `forceActivity`; `:98-163` jika `last_study_date` bukan hari
  ini/kemarin → `updateStreak(uid, '', 0, best)` — **write saat read**.
- `provider_profil.dart:76-80`: `getUser`, `getStreak` (yang juga `getUser`), `getQuizStats`,
  `getProgress` (yang memanggil `getUser` + `getQuizStats` + streak lagi).
- **Dampak:** membuka Profil/Progres memicu hingga 3× baca dokumen user yang sama, 2× scan
  `quiz_history` penuh, dan 1× write streak saat read; biaya Firestore naik, offline/rules
  ketat bisa error, dan ada race antar pemanggil.
- **Perbaikan:** pisahkan `computeStreak()` (murni) dari `recordStudyActivity()` (tulis hanya
  saat aksi belajar/kuis); `loadProfileData` ambil dokumen user sekali lalu hitung turunannya
  dari objek yang sama; `getProgress` tidak memanggil `getQuizStats` bila pemanggil sudah punya.
- **Test:** spy service: `getProgress()` tidak melakukan write & hanya 1 baca user;
  `loadProfileData()` ≤ 1 baca user + 1 baca stats; unit test fungsi murni streak.

### HIK-012 — `getQuizStats` & `getQuizHistory` tanpa limit (P2)
- `firebase_data_service.dart:181-223`: `getQuizStats` `.get()` seluruh `quiz_history` lalu
  loop semua dokumen; `:225-246`: `getQuizHistory` `.orderBy('created_at', descending: true).get()`
  tanpa `.limit()`, dan memutasi map untuk mengubah `Timestamp` → ISO string.
- Pemanggil: `provider_profil.dart:79`, `layanan_progres.dart:27`, `provider_misi.dart:82`.
- **Dampak:** biaya baca tumbuh linear dengan riwayat; latensi Profil/Progres/Beranda naik;
  memori naik. Ini juga memperparah HIK-011.
- **Perbaikan:** simpan agregat (`total_completed`, high per tipe) di dokumen user/stats yang
  diupdate atomik saat kuis selesai; `getQuizHistory` beri `limit(20)` + pagination
  (`startAfter`); jangan mutasi map data mentah (buat map baru).
- **Test:** seed 500 riwayat → `getQuizStats` tetap ≤1 read stats; history mengembalikan
  maksimal N dan halaman berikutnya; map input tidak berubah.

### HIK-042 — Statistik SRS ditulis tiap jawaban tetapi tidak pernah dibaca (P3)
- `layar_kuis.dart:143` memanggil `ProgressService.updateSrsStat` tiap jawaban;
  `layanan_progres.dart:212-223` → `firebase_data_service.dart:425-476` (transaksi per
  jawaban). `getSrsStats` hanya didefinisikan/dibungkus, tidak ada layar yang memanggilnya.
- **Dampak:** setiap jawaban kuis = 1 transaksi tulis Firestore (biaya + latensi) untuk data
  yang tidak bermanfaat.
- **Perbaikan:** putuskan produk: implementasikan review SRS berbasis `srs_stats`, atau
  hentikan penulisan dan hapus koleksinya. Jika dipertahankan, tulis batch di akhir kuis.

## 5. Layar & Interaksi

### HIK-013 — Splash menunggu 4 detik tetap (P2)
- `layar_splash.dart:49` memakai `Timer(Duration(seconds: 4), ...)`; animasi hanya 1,5 detik
  (`:33-36`), route ditentukan setelah timer habis (`:50-85`).
- **Dampak:** setiap cold start (termasuk pengguna yang sudah login) terasa lambat 4 detik.
- **Perbaikan:** jalankan inisialisasi/penentuan route paralel dengan animasi; navigasi
  begitu animasi minimum (~1–1,5 detik) dan sesi siap; uji cold/warm start.

### HIK-015 — Audio pelafalan kana selalu lewat TTS (P2)
- `layanan_audio.dart:64-102`: untuk path karakter, `char = getCharFromAudioPath(path)` selalu
  terisi → `if (char.isNotEmpty)` → `_tts.speak(char)`; cabang pemutaran file (`:82-90`) hanya
  tercapai untuk SFX. `assets/audio/` hanya berisi `wrong.wav`, `win.wav`, `correct.wav`.
- **Dampak:** pelafalan bergantung kualitas/ketersediaan TTS perangkat; niat rekaman kana
  tidak terwujud.
- **Perbaikan:** coba putar file aset terlebih dahulu (jika ada), fallback ke TTS bila aset
  tidak ada/gagal; tambahkan file audio atau sesuaikan `effectiveAudioPath`; unit test
  pemilihan jalur audio + pastikan SFX tetap lewat player SFX.

### HIK-022 — Reset sandi: keyboard menutup form & gradien hardcode (P2)
- `reset_sandi.dart:97` `resizeToAvoidBottomInset: false`, `:146,180,197,226` `Spacer` di
  Column non-scrollable, `:101`/`:68`/`:426` warna hardcode.
- **Dampak:** saat keyboard terbuka field/tombol tertutup dan tidak bisa di-scroll; mode
  gelap tetap hijau terang dengan teks putih.
- **Perbaikan:** aktifkan resize default + `SingleChildScrollView`/`LayoutBuilder`, ganti token
  warna via `context.hiKata`, uji 320×568 dan text scale.

### HIK-031 — Ulasan pengalaman: sukses palsu, email hardcode, tag tidak stabil (P2)
- `layar_pengalaman.dart:72-139`: hasil `canLaunchUrl`/`launchUrl` diabaikan di dalam
  `try/catch (_) {}`, lalu selalu menyimpan `prefs.setInt/String('review_*')` dan menampilkan
  dialog "terima kasih"; email hardcode Bahasa Indonesia (`:77-90`); `review_tag` menyimpan
  string terjemahan (`:101`); `_loadLastReview` mengakses `context.t` sebelum await (`:37-47`);
  `_deleteReview`/`_editReview` bisa `setState` setelah dispose (`:49-70`).
- **Dampak:** umpan balik hilang padahal UI bilang sukses; email tetap Indonesia di locale EN;
  tag berubah bahasa saat locale diganti; risiko exception.
- **Perbaikan:** cek hasil `launchUrl`; hanya simpan/tampilkan sukses jika benar-benar
  terkirim; tawarkan salin email bila gagal; i18n untuk subjek/body; simpan key tag stabil
  (`fun`), bukan label; tambah `if (!mounted) return` setelah await.

### HIK-032 — Kamus: `FlutterTts` ketiga, tooltip hardcode, pencarian minim (P2)
- `layar_kamus.dart:16` membuat `FlutterTts` baru; `:26-34` `setLanguage('ja-JP')`,
  `speechRate 0.5`; `:37-41` dispose hanya `stop()` tanpa await; `:226` tooltip hardcode
  `'Dengarkan'`; `:48-55` pencarian hanya `toLowerCase().contains` pada Jepang/romaji/arti.
  TTS lain ada di `layanan_audio.dart:12` dan `layanan_pelafalan.dart`.
- **Dampak:** tiga engine TTS (native resource berat, kecepatan beda 0.5 vs 0.38), potensi
  leak, tooltip tetap Indonesia di locale EN, pencarian tidak menemukan variasi.
- **Perbaikan:** pakai `PronunciationService.speak`, masukkan tooltip ke i18n, normalisasi
  query (trim/lowercase/macron opsional) + debounce, dispose controller/audio dengan benar.

### HIK-037 — Latihan menulis: coretan tidak memicu repaint, grid hardcode (P2)
- `widget/pembelajaran/kanvas_gambar.dart:48-52`: `shouldRepaint` membandingkan
  `oldDelegate.strokes != strokes`, padahal list yang sama dimutasi di
  `layar_latihan_menulis.dart:24-35` (`old == new` → `false`).
- `layar_latihan_menulis.dart:37-39` `_onPanEnd` kosong; `:24-35` `setState` tiap
  `onPanUpdate`; `:307` `_GridPainter.shouldRepaint` selalu `false` (grid tidak ikut tema
  gelap); `:185-203` hanya undo & clear, tanpa tombol selesai/validasi/simpan.
- **Dampak:** coretan baru bisa tidak tampil sampai repaint eksternal; rebuild seluruh layar
  tiap pointer move; grid tidak menyesuaikan dark mode; tidak ada umpan balik penilaian.
- **Perbaikan:** salin list / tambah counter revisi agar `shouldRepaint` benar; bandingkan
  `lineColor` untuk grid; gunakan `RepaintBoundary`/`Listenable` agar tidak rebuild halaman;
  tambahkan mekanisme selesai/penilaian sederhana bila fitur ingin bernilai belajar.

### HIK-038 — Panduan aksara: warna hardcode & level selesai hanya karena menutup sheet (P2)
- `layar_panduan_aksara.dart:30` `color: AppColors.primaryGreen`; `:166-205` banner putih
  hardcode (`Colors.white`, teks `AppColors.textPrimary/textMuted`); `:189,197`.
- `widget/belajar/kartu_panduan_aksara.dart:99-110`: `showModalBottomSheet(...).then` →
  `completeScriptGuide(index)` tanpa aksi konfirmasi; `provider_profil.dart:210-224` menambah
  `script_guide_level` + `addXp(20)` lalu reload.
- **Dampak:** banner putih menyilaukan di tema gelap; pengguna mendapat status selesai + 20 XP
  hanya dengan membuka lalu menutup bottom sheet.
- **Catatan copy (tanpa ID terpisah):** banner di layar tertulis "+5 XP tiap level selesai"
  (`scriptGuide.xpPerLevel`), sedangkan kartu menampilkan "+20 XP" dan kode memberi 20 XP —
  selaraskan teks dengan `XpRules` (lihat HIK-030).
- **Perbaikan:** pakai token `context.hiKata` untuk header/banner; tambahkan tombol eksplisit
  "Tandai selesai" dan jangan auto-complete di `.then`; uji golden dark mode.

### HIK-041 — Notifikasi: zona waktu hardcode, exact alarm rapuh, `cancelAll` hanya id 101 (P3)
- `layanan_notifikasi.dart:27` `tz.setLocalLocation(tz.getLocation('Asia/Jakarta'))`;
  `:111-135` dan `:174-188` memakai `AndroidScheduleMode.exactAllowWhileIdle`;
  `:247-255` `cancelAll()` hanya `cancel(id: 101)` (tidak 102/103/998/999);
  `main.dart:29` memanggil `scheduleInactivityReminder` tiap start dan setiap `resumed`
  (`main.dart:31-42`).
- **Dampak:** pengguna di luar WIB menerima notifikasi di jam salah; di perangkat yang
  menolak exact alarm, `zonedSchedule` error (ditangkap `try/catch`?) dan pengingat tidak
  pernah muncul; mematikan pengingat harian tidak menghapus pengingat inaktivitas/test;
  reschedule berulang menambah beban dan dapat mengganti jadwal yang menunggu.
- **Perbaikan:** gunakan zona waktu perangkat (`tz.local` setelah inisialisasi timezone)
  atau simpan zona pengguna; gunakan mode inexact atau cek `canScheduleExactNotifications()`;
  ubah `cancelAll` memakai `cancelAll()` plugin atau batalkan semua id relevan; jadwalkan
  pengingat inaktivitas saat aplikasi background (bukan resume), sediakan opsi nonaktif.

## 6. Keandalan & Platform

### HIK-026 — Android release tidak punya izin INTERNET (P0, Likely)
- `android/app/src/main/AndroidManifest.xml:1-8` tidak memuat `INTERNET`; izin hanya ada di
  `src/debug/AndroidManifest.xml:1-7` dan `src/profile/AndroidManifest.xml:1-7`. Merged debug
  memuat INTERNET, tetapi manifest plugin Firebase inti yang diperiksa tidak menambahkannya.
- **Dampak:** APK/AAB release tidak bisa membuka koneksi jaringan → login/daftar Firestore
  gagal, sinkronisasi progres/misi/leaderboard mati; aplikasi praktis tidak bisa dipakai.
- **Perbaikan:** tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` di
  manifest `main`; build release dan periksa merged manifest release; uji login + muat dasbor
  di perangkat release; tambahkan pengecekan CI.
- **Status confidence:** sumber (manifest main absen) terkonfirmasi; dampak runtime berstatus
  Likely karena merged manifest release belum dibangun pada audit ini.

### HIK-033 — iOS tanpa deskripsi izin kamera/galeri (P1)
- `hero_profil.dart:22-66` memanggil `ImagePicker().pickImage(source: camera/gallery)`;
  `ios/Runner/Info.plist:1-70` tidak memuat `NSCameraUsageDescription` maupun
  `NSPhotoLibraryUsageDescription`; entitlement Sign in with Apple juga tidak ada padahal
  `firebase_auth_service.dart:108-134` ada.
- **Dampak:** di iOS membuka kamera/galeri akan menghentikan aplikasi (iOS mewajibkan usage
  description); login Apple tidak dapat diaktifkan tanpa entitlement.
- **Perbaikan:** tambahkan key Info.plist dengan teks terlokalisasi yang menjelaskan alasan,
  plus `NSPhotoLibraryAddUsageDescription` bila menyimpan; entitlement Apple hanya jika
  tombol login Apple diaktifkan (lihat HIK-014); uji di perangkat/simulator iOS.

### HIK-017 — `Firebase.initializeApp` tanpa try/catch & tanpa global error boundary (P2)
- `main.dart:18-64`: `await Firebase.initializeApp(options: ...)` (`:23`) tanpa `try/catch`;
  `runApp` (`:64`) tidak dibungkus error boundary; tidak ada `FlutterError.onError`/
  `PlatformDispatcher.instance.onError`.
- **Dampak:** jika init gagal, aplikasi bisa berhenti di layar kosong tanpa pesan; error widget
  di produksi tidak terlihat/dilaporkan.
- **Perbaikan:** bungkus init dengan try/catch → layar error ramah + tombol coba lagi; pasang
  global handlers; integrasikan crash reporting (HIK-045).

### HIK-003 — Semua tulis Firestore menelan error (sukses palsu) (P2)
- Seluruh method `FirebaseDataService` (contoh `:25`, `:36`, `:46`, `:63`, `:73`, `:120`,
  `:140`, `:151`, `:177`, `:269`, `:296`, `:381`, `:460`, `:497`) menangkap exception dan
  hanya `debugPrint`; banyak `void` atau default value. UI seperti
  `provider_profil.dart:178-191` (`updateName` selalu `return true` bila userId ada),
  `layar_hasil_kuis.dart:58-81` (abaikan hasil `handleQuizSubmission`), dan
  `layar_pengalaman.dart:98-108` melaporkan sukses.
- **Dampak:** pengguna melihat "berhasil" padahal offline/rules/kuota gagal; XP/progres/misi
  hilang tanpa deteksi; debugging produksi buta.
- **Perbaikan:** kontrak `Future<Result<T>>` atau typed exception, tangani di UI
  (snackbar/dialog i18n + retry), bedakan error permanen vs sementara, tambahkan connectivity
  check minimal, log ke crash reporting. Lakukan bertahap per service + test.

### HIK-040 — Nama aplikasi tidak konsisten antar platform & teks (P3)
- Android `android:label="HI Kata"` (`AndroidManifest.xml:10`); iOS `CFBundleDisplayName`
  `Hikata`, `CFBundleName` `hikata` (`Info.plist:9-18`); teks "HI Kata" di splash/email review
  (`layar_pengalaman.dart:87`); README `# hikata`; package `ppkd_b6`.
- **Dampak:** nama di home screen Android vs iOS berbeda; identitas merek lemah.
- **Perbaikan:** tetapkan satu nama tampilan (mis. "HI Kata"), samakan label Android, display
  name iOS, teks aplikasi, email, README; rename package internal ditunda/hati-hati.

## 7. Yang Sudah Terverifikasi Berjalan

- Alur utama debug dapat dirender dan diuji: 5 tes lulus, 11 screenshot layar berhasil
  dibuat dengan Firebase tiruan (lihat `09-TESTING.md`).
- Data statis: Hiragana 16 grup/92 karakter, Katakana 16/92, panduan aksara 8 item, kosakata
  49 entri (diverifikasi silang dari kode).
- `flutter analyze`: 0 error, 2 warning (di file tes), 87 info (lihat `09-TESTING.md`).

## 8. Regression Watchlist

1. **Urutan migrasi data:** HIK-001 (`created_at_str`/`created_date`), HIK-036 (rekor lama),
   HIK-034 (learned lama), HIK-025 (level), HIK-008 (state provider) harus punya rencana
   backfill/kompatibilitas sebelum mengubah kontrak.
2. **Konsistensi XP:** HIK-010, 025, 030, 038, 042 saling memengaruhi; tetapkan `XpRules`
   tunggal dan test per aturan sebelum mengubah angka.
3. **Auth/akun:** HIK-005, 006, 008, 035 menyentuh sesi & penghapusan data; uji dengan akun
   emulator untuk email/password dan Google (jika diaktifkan).
4. **Platform:** perubahan manifest/Info.plist (HIK-026, HIK-033) harus diikuti build nyata di
   Android release dan iOS device/simulator sebelum dianggap selesai.
