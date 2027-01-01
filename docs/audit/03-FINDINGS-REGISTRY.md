# 03 — Findings Registry (Master)

Registry tunggal seluruh temuan audit. Setiap temuan punya ID unik, severity (P0–P3),
confidence (Confirmed / Likely / Unverified), bukti file:baris, root cause, dampak,
rekomendasi, regression risk, test case, dan estimasi effort (S ≤ 0,5 hari; M 0,5–2 hari;
L 2–5 hari). Total **45 temuan**.

> Dokumen domain (`04-BUGS`, `05-SECURITY`, `06-DATABASE-API`, `07-FRONTEND-UIUX`,
> `08-PERFORMANCE`, `09-TESTING`, `10-TECH-DEBT`, `11-DEVELOPER-EXPERIENCE`,
> `12-REMEDIATION-ROADMAP`) memberi analisis lebih dalam untuk area terkait.

## Legenda
- **Severity:** P0 blocker rilis · P1 kritis (data/PII/crash/fitur inti) · P2 mayor · P3 minor.
- **Confidence:** Confirmed = terbukti di kode/konfigurasi/output; Likely = bukti kuat, perlu
  verifikasi runtime; Unverified = butuh lingkungan di luar repo.
- **Effort:** S / M / L (lihat di atas).

---

## A. P0 & P1

### HIK-026 — Android release tidak punya izin INTERNET
- **Severity:** P0 · **Confidence:** Likely (bukti manifest kuat; merged release belum dibangun) · **Kategori:** Platform / Bug rilis
- **Bukti:** `android/app/src/main/AndroidManifest.xml:1-8` (tidak ada `INTERNET`); `android/app/src/debug/AndroidManifest.xml:1-7` dan `android/app/src/profile/AndroidManifest.xml:1-7` (ada `INTERNET`); merged debug `build/app/intermediates/merged_manifests/debug/processDebugManifest/AndroidManifest.xml` memuat `INTERNET`; manifest plugin `firebase_core-4.11.0`, `firebase_auth-6.5.4`, `cloud_firestore-6.6.0`, `flutter_local_notifications-22.0.1` di pub cache tidak menambah `INTERNET`.
- **Root cause:** Izin `INTERNET` hanya disediakan manifest debug/profile untuk tooling Flutter; manifest `main` (dipakai release) tidak pernah ditambahi. Plugin Firebase tidak otomatis menambahkannya.
- **Dampak:** APK/AAB release tidak dapat membuka koneksi jaringan → login/daftar Firestore gagal, sinkronisasi progres/misi/leaderboard mati; aplikasi praktis tidak bisa dipakai.
- **Rekomendasi:** Tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` di manifest `main`; jalankan `flutter build apk --release` lalu periksa merged manifest release (dan uji di perangkat); tambahkan pengecekan CI.
- **Regression risk:** Rendah. Perlu pastikan tidak ada kebijakan privasi/Play yang terpengaruh (INTERNET normal).
- **Test case:** build release → assert `android.permission.INTERNET` di merged manifest; smoke test login + muat dasbor di release build.
- **Effort:** S

### HIK-001 — Misi "lesson" tidak pernah selesai
- **Severity:** P1 · **Confidence:** Confirmed · **Kategori:** Bug / Data
- **Bukti:** `lib/layanan/firebase_data_service.dart:277-299` (`created_at_str = DateTime.now().toIso8601String()`, contoh `2027-01-01T14:05:00.000`); `:332-346` (`hasLearnedCharacterOn` memakai `.where('created_at_str', isGreaterThanOrEqualTo: '$dateStr-00:00:00').where('created_at_str', isLessThanOrEqualTo: '$dateStr-23:59:59')`); `lib/provider/provider_misi.dart:74-75` (`isLessonDone`).
- **Root cause:** Format string tidak cocok. Nilai ISO punya `T` (0x54) setelah tanggal; batas atas memakai `-` (0x2D) setelah tanggal. Secara leksikografis semua nilai `YYYY-MM-DDT…` lebih besar dari `YYYY-MM-DD-23:59:59`, sehingga query selalu kosong.
- **Dampak:** Misi harian pertama (50 XP) tidak pernah completed/claimable; pengguna melihat progres 0 walau sudah belajar karakter baru hari itu. Menurunkan retensi & kepercayaan pada misi.
- **Rekomendasi:** Simpan field tanggal terpisah `created_date: 'yyyy-MM-dd'` saat menulis (dan backfill data lama) lalu query `isEqualTo: dateStr`; atau gunakan `Timestamp` dan rentang `[startOfDay, endOfDay)` dengan `Timestamp`. Perbaiki sekaligus `created_at_str` agar konsisten.
- **Regression risk:** Query existing `created_at_str` mungkin butuh indeks; backfill data lama bisa berat → lakukan bertahap. Pastikan timezone lokal konsisten dengan `todayStr` di `provider_misi`.
- **Test case:** unit test `hasLearnedCharacterOn` dengan fake Firestore (dokumen dibuat hari ini, kemarin, besok) → true hanya hari ini; widget test misi lesson completed setelah aksi belajar.
- **Effort:** S–M

### HIK-002 — Foto profil base64 di dokumen `users/{uid}`
- **Severity:** P1 · **Confidence:** Confirmed · **Kategori:** Data / Privasi / Performa
- **Bukti:** `lib/layanan/firebase_data_service.dart:50-66` (`uploadProfilePicture`: baca file → base64 → `update({'photoUrl': 'data:image/...;base64,...'})`); `lib/provider/provider_profil.dart:226-244` (`updateProfilePicture` juga `updatePhotoURL` Firebase Auth dengan data URL); `lib/widget/profil/hero_profil.dart:22-66` (`ImagePicker` maxWidth/maxHeight 200, quality 50).
- **Root cause:** Foto disimpan inline di dokumen Firestore alih-alih di Firebase Storage (yang dependency-nya sudah ada tapi tak dipakai).
- **Dampak:** Batas 1 MiB/dokumen Firestore dapat terlampaui / write gagal senyap (HIK-003); setiap pembacaan dokumen user (profil, misi, progres, leaderboard) membawa string base64 besar → bandwidth & biaya baca membengkak, leaderboard mengirim foto semua user ke semua klien (HIK-028); `updatePhotoURL` Firebase Auth tidak dirancang untuk data URL besar.
- **Rekomendasi:** Pindahkan foto ke Firebase Storage (path `users/{uid}/avatar.jpg`, upload + `getDownloadURL`), simpan URL pendek di `photoUrl`; atau hapus upload foto jika tidak prioritas. Migrasi: bersihkan `photoUrl` base64 lama, isi Storage, hapus `firebase_storage` jika tidak dipakai.
- **Regression risk:** Perubahan kontrak field `photoUrl` (dari data URL ke https URL); pastikan semua pemakai (`hero_profil`, `profile_provider`, `layar_profil`) membaca URL baru dan menangani null. Rules Storage wajib disiapkan.
- **Test case:** upload gambar 1–2 MB → dokumen user tetap <10 KB, URL Storage dapat diakses; widget test hero profil menampilkan `NetworkImage` & fallback emoji.
- **Effort:** M

### HIK-027 — Papan peringkat: field mismatch, highlight & user baru rusak
- **Severity:** P1 · **Confidence:** Confirmed · **Kategori:** Bug / Data
- **Bukti:** `lib/layanan/firebase_data_service.dart:82-94` (`getTopUsersByXp` → `.orderBy('xp', descending: true).limit(limit).get()` lalu `docs.map((doc) => doc.data())` — **tanpa** `id`/uid); `lib/layar/layar_papan_peringkat.dart:96-99` (`user['id'] == _currentUserId || user['email'] == _currentUserId`), `:118` (`user['nama']`), `:119-121` (`xp`, `level`, `avatar`); penulis nama: `lib/layanan/firebase_auth_service.dart:20-51` (field `'name'`), `firebase_data_service.dart:40-48` (`updateName` → `'name'`).
- **Root cause:** Pembaca memakai nama field berbeda dari yang ditulis (`nama` vs `name`) dan mengandaikan field `id` ada di dokumen (padahal ID ada di `doc.id`). Query `orderBy('xp')` juga mengecualikan dokumen yang belum punya field `xp`.
- **Dampak:** Semua nama tampil "Pengguna"; highlight "kamu" tidak pernah aktif; user baru (belum pernah dapat XP) tidak muncul di daftar; urutan tidak mencerminkan pengguna baru; fitur leaderboard praktis rusak.
- **Rekomendasi:** Kembalikan `{'uid': doc.id, ...doc.data()}`; baca `user['name']`; pastikan dokumen user selalu dibuat dengan `xp: 0, level: 1, current_streak: 0, ...` sejak registrasi (backfill dokumen lama); tambah fallback `name ?? displayName ?? 'Pengguna'`.
- **Regression risk:** Rendah; tap jika dokumen lama tidak punya `xp` → backfill atau query fallback.
- **Test case:** unit test `getTopUsersByXp` dengan fake snapshot (nama, uid, xp) → map memuat `uid`; widget test `LayarPapanPeringkat` menampilkan nama asli & highlight user aktif; test user tanpa `xp` tetap muncul setelah backfill.
- **Effort:** S

### HIK-028 — Papan peringkat membocorkan seluruh dokumen user (email, foto)
- **Severity:** P1 · **Confidence:** Confirmed · **Kategori:** Keamanan / Privasi
- **Bukti:** `lib/layanan/firebase_data_service.dart:84-89` (query `.collection('users').get()` lalu return `doc.data()` penuh); field dokumen user mencakup `email`, `photoUrl` (base64), `uid`, `lastActive` (`firebase_auth_service.dart:20-51`); `lib/layar/layar_papan_peringkat.dart` hanya butuh `name/xp/level/avatar`.
- **Root cause:** Tidak ada proyeksi data publik / koleksi terpisah untuk leaderboard; seluruh dokumen user dikirim ke setiap klien yang membuka layar.
- **Dampak:** Setiap pengguna bisa membaca email dan foto semua pengguna lain (pelanggaran privasi/UU PDP/GDPR), payload besar karena base64 (HIK-002), memperparah risiko bila rules longgar (HIK-016).
- **Rekomendasi:** Buat koleksi publik minimal `leaderboard/{uid}` (`name`, `avatar`, `xp`, `level`, `updated_at`) yang ditulis via trigger/Cloud Function atau client dengan rules ketat; leaderboard membaca koleksi itu saja. Jangan pernah expose `users/{uid}` kolektif; rules `users/{uid}` hanya boleh dibaca pemilik. Bila tetap di `users`, gunakan query projection (`select`) jika didukung SDK dan pastikan rules membatasi field.
- **Regression risk:** Sinkronisasi data leaderboard harus dijaga (trigger/backfill); perubahan rules dapat memutus fitur lain → uji emulator.
- **Test case:** Firebase emulator rules test: user A tidak bisa list `users` atau baca `users/{B}`; dapat baca `leaderboard/{B}`; payload leaderboard tidak memuat `email`/`photoUrl`.
- **Effort:** M

### HIK-033 — iOS tanpa deskripsi izin kamera/galeri (`image_picker`)
- **Severity:** P1 · **Confidence:** Confirmed · **Kategori:** Platform / Keamanan
- **Bukti:** `lib/widget/profil/hero_profil.dart:22-66` memanggil `ImagePicker().pickImage(source: ImageSource.camera)` dan `ImageSource.gallery`; `ios/Runner/Info.plist:1-70` tidak memuat `NSCameraUsageDescription` maupun `NSPhotoLibraryUsageDescription` (grep 0); juga tidak ada entitlement Sign in with Apple padahal `firebase_auth_service.dart:108-134` ada.
- **Root cause:** Konfigurasi Info.plist template tidak diperbarui saat fitur foto ditambahkan.
- **Dampak:** Di iOS, membuka kamera/galeri untuk foto profil akan meng-crash aplikasi (iOS menghentikan app yang mengakses API tanpa usage description). Fitur login Apple juga tidak bisa diaktifkan tanpa entitlement.
- **Rekomendasi:** Tambahkan `NSCameraUsageDescription` dan `NSPhotoLibraryUsageDescription` (string terlokalisasi, jelas alasan), serta `NSPhotoLibraryAddUsageDescription` bila menyimpan; tambahkan entitlement `com.apple.developer.applesignin` hanya jika tombol Apple diaktifkan; uji di perangkat/simulator iOS.
- **Regression risk:** Rendah; pastikan teks deskripsi sesuai kebijakan App Review (tidak generik).
- **Test case:** build iOS → pilih "Kamera" & "Galeri" di hero profil tanpa crash; unit/static check Info.plist memuat kedua key.
- **Effort:** S

### HIK-035 — Hapus akun tidak tuntas; kegagalan Auth ditelan
- **Severity:** P1 · **Confidence:** Confirmed · **Kategori:** Privasi / Data / Bug
- **Bukti:** `lib/layar/layar_profil.dart:521-557` (panggil `FirebaseDataService.instance.deleteUser(userId)` → `prefs.clear()` → `FirebaseAuth.instance.currentUser?.delete()` dalam `try/catch (_) { await authProv.logout(); }` → navigasi ke LoginScreen); `lib/layanan/firebase_data_service.dart:68-75` hanya `collection('users').doc(uid).delete()`; subkoleksi `quiz_history`, `learned_characters`, `claimed_missions`, `srs_stats`, `achievements` tidak disentuh.
- **Root cause:** Penghapusan hanya di level dokumen user; tidak ada panggilan re-autentikasi sebelum `delete()` (Firebase mewajibkan login terbaru untuk operasi sensitif), dan error ditelan tanpa memberi tahu user.
- **Dampak:** (a) Data pribadi (riwayat kuis, karakter dipelajari, klaim misi, SRS) tertinggal permanen di Firestore meski user mengira akun terhapus; (b) bila `delete()` gagal karena `requires-recent-login`, akun Auth tetap aktif tetapi dokumen profil sudah hilang — user tidak bisa login normal lagi dan data yatim; (c) tidak ada umpan balik error.
- **Rekomendasi:** Minta re-autentikasi (`reauthenticateWithCredential`) sebelum hapus; hapus subkoleksi (recursive delete via Cloud Function/callable atau batch loop client) lalu dokumen user, lalu `currentUser.delete()`; tangani error dengan pesan jelas; jangan logout diam-diam sebagai fallback sukses. Siapkan kebijakan retensi & hapus data Storage jika ada.
- **Regression risk:** Alur hapus lebih panjang (re-auth) → uji login email/password dan Google; pastikan user bisa membatalkan; jangan hapus sebelum re-auth sukses.
- **Test case:** integration test (emulator/Firebase test project): buat user + data → hapus akun dengan sesi lama → harus muncul prompt re-auth; setelah sukses, auth user & semua dokumen/subkoleksi hilang. Test unit memastikan exception tidak ditelan.
- **Effort:** M–L

---

## B. P2 — Bug Fungsional, Logika & UX

### HIK-003 — Semua tulis Firestore menelan error (sukses palsu)
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / Keandalan
- **Bukti:** `lib/layanan/firebase_data_service.dart` seluruh method: `getUser:25`, `updateAvatar:36`, `updateName:46`, `uploadProfilePicture:63`, `deleteUser:73`, `addXp:120`, `updateProgress:140`, `updateScriptGuideLevel:151`, `insertQuizHistory:177`, `updateStreak:269`, `markCharacterAsLearned:296`, `claimMission:381`, `updateSrsStat:460`, `unlockAchievement:497`, `...`; method `void`/default. Contoh UI: `lib/provider/provider_profil.dart:178-191` `updateName` selalu `return true` bila userId ada; `lib/layar/kuis/layar_hasil_kuis.dart:58-81` mengabaikan hasil `handleQuizSubmission`; `layar_pengalaman.dart:98-108` menyimpan ke prefs + dialog sukses.
- **Root cause:** Service menangkap semua `FirebaseException`/network error dengan `debugPrint`, tidak ada propagasi error atau Result type.
- **Dampak:** Pengguna melihat "berhasil" padahal gagal (offline, rules menolak, kuota habis); XP/progres/misi hilang tanpa deteksi; debugging produksi buta (HIK-045).
- **Rekomendasi:** Buat kontrak service mengembalikan `Future<Result<T>>` atau melempar typed error; tangani di UI (snackbar/dialog i18n + retry); bedakan error permanen vs sementara; tambahkan connectivity check minimal; log error ke crash reporting.
- **Regression risk:** Perubahan signature banyak file; lakukan bertahap per service, tambah test; pastikan alur offline tidak membuat crash baru.
- **Test case:** fake service yang melempar exception → `updateName` mengembalikan false & UI menampilkan error; `claimMission` gagal → status misi tidak berubah; integrasi offline toggle.
- **Effort:** M–L

### HIK-004 — SQLite `DatabaseHelper` mati + SHA-256 tanpa salt
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Tech debt / Keamanan
- **Bukti:** `lib/database/database_helper.dart:1-7` (`sqflite`, `crypto`, `path`), `:18` (`sha256.convert(bytes)` tanpa salt); tidak ada file lain yang mengimpor `database_helper.dart` (grep seluruh `lib/` hanya file itu yang memuat `sqflite`/`crypto`).
- **Root cause:** Migrasi ke Firestore tidak membersihkan layer SQLite lama.
- **Dampak:** Bingung kontributor (dua sumber kebenaran), dependency & kode mati menambah ukuran build, pola hash tidak aman bila kelak dipakai, risiko bug di masa depan.
- **Rekomendasi:** Hapus `database_helper.dart` beserta dependency `sqflite`, `crypto`, `path` (cek `user_model_firebase.g.dart` tidak bergantung), atau jika perlu offline DB, rancang ulang dengan enkripsi/secure storage. Jangan gunakan SHA-256 tanpa salt untuk password; autentikasi sudah di Firebase Auth.
- **Regression risk:** Rendah setelah dipastikan tidak ada import tersembunyi/part file.
- **Test case:** `grep -r database_helper lib` kosong; `flutter analyze` tetap 0 error; build sukses.
- **Effort:** S

### HIK-005 — Register berhasil lalu diarahkan ke LoginScreen
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / Auth
- **Bukti:** `lib/layar/daftar.dart:94-113` (`await authProv.register(...)` → `Future.delayed(900ms)` → `Navigator.pushReplacement(LoginScreen())`); `AuthProvider.register` (`provider_autentikasi.dart:38-56`) memanggil `createUserWithEmailAndPassword` yang langsung login; `layar_splash` menganggap `currentUser != null` = sudah login.
- **Root cause:** Navigasi ditulis untuk alur lama (register tidak auto-login), tidak diperbarui setelah auto-login Firebase.
- **Dampak:** User baru dipaksa login ulang padahal sesi sudah aktif; membingungkan, berpotensi muncul dialog/state ganda (`AuthProvider` memuat user di awal, layar Login menampilkan form lagi); setelah app dibuka ulang langsung masuk (perilaku tak terduga).
- **Rekomendasi:** Setelah register sukses langsung `pushAndRemoveUntil(TataUtama)` (dan panggil `ProfileProvider.refresh`/`MissionProvider.loadMissions`); hilangkan delay 900 ms yang tak perlu; pastikan dokumen user sudah dibuat di Firestore.
- **Regression risk:** Pastikan alur onboarding tetap benar jika user baru harus menyelesaikan langkah pengenalan; gunakan flag prefs yang tepat.
- **Test case:** widget/integration test: isi form daftar valid → submit → berada di `TataUtama` dan `FirebaseAuth.currentUser != null`; test daftar gagal menampilkan error.
- **Effort:** S

### HIK-006 — Reset password membocorkan keberadaan akun
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Keamanan / Auth
- **Bukti:** `lib/layanan/firebase_auth_service.dart:148-160` (`checkEmailExists` query `collection('users').where('email', isEqualTo: email)`); `lib/provider/provider_autentikasi.dart:112-136` (`resetPassword` cek `exists` lalu memilih pesan error/sukses berbeda).
- **Root cause:** Enumeration check eksplisit sebelum `sendPasswordResetEmail`, bukan respons seragam.
- **Dampak:** Penyerang bisa mengetahui email terdaftar (account enumeration); query `users` by email juga butuh akses baca koleksi yang bila rules longgar memperbesar kebocoran.
- **Rekomendasi:** Selalu panggil `sendPasswordResetEmail`, tampilkan pesan sukses generik yang sama ("Jika email terdaftar, tautan reset telah dikirim"), tangani error `user-not-found` secara identik; hapus `checkEmailExists` (atau batasi hanya untuk use case lain dengan rules).
- **Regression risk:** Pesan sukses generik mungkin dianggap kurang informatif; dokumentasikan di UI.
- **Test case:** reset untuk email terdaftar vs tidak terdaftar → UI & (idealnya) timing sama; unit test provider memastikan tidak ada query `users`.
- **Effort:** S

### HIK-007 — Latihan cepat bisa punya <4 opsi (bahkan 1)
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / Kuis
- **Bukti:** `lib/data/data_kuis.dart:90-165` (`generateQuickPractice`/`generateLevelQuiz` membangun opsi dari `learnedCharacters` yang tersedia; tidak ada pengecekan minimum/ pengisian distractor). `_buildQuestions` mengambil maksimal 3 `wrongOptions` dari `pool` tanpa syarat panjang; jika `pool.length < 4`, opsi yang dihasilkan kurang dari 4.
- **Root cause:** Pool opsi salah berasal dari huruf yang sudah dipelajari saja; jika jumlahnya sedikit, opsi menyesuaikan tanpa syarat 4 pilihan unik.
- **Dampak:** Soal dengan 1–3 opsi membuat kuis terlalu mudah/aneh, layout jawaban rusak, dan skor pembanding tidak valid; pengalaman belajar kacau.
- **Rekomendasi:** Selalu hasilkan 4 opsi unik: ambil distractor dari seluruh `allTableChars` (bukan hanya learned), campur, dan jika pool total <4 tampilkan pesan "belajar minimal 4 huruf dulu" atau jadikan opsi benar/salah biner yang jelas.
- **Regression risk:** Rendah; pastikan tidak ada duplikat romaji/arti dan `correctIndex` dihitung ulang setelah shuffle.
- **Test case:** unit test parameterized untuk `learnedCount = 0..5`: hasil selalu `options.length == 4` unik & `correctIndex` valid; widget test latihan cepat saat 1 huruf dipelajari.
- **Effort:** S

### HIK-008 — `ProfileProvider.clear()` tidak reset `photoUrl` dan `unlockedAchievements`
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / Privasi
- **Bukti:** `lib/provider/provider_profil.dart:246-270` — field direset: `avatar`, `userName`, `userEmail`, `learnedCharacters`, `joinDate`, `currentStreak` … `level`; **tidak** direset: `photoUrl` (deklarasi `:12`) dan `unlockedAchievements` (`:31`).
- **Root cause:** Reset manual satu per satu tanpa daftar field terpusat; dua field terlewat.
- **Dampak:** Setelah logout/ganti akun, foto profil dan daftar badge user sebelumnya masih tampil di layar berikutnya sampai `loadProfileData()` selesai (atau selamanya jika gagal); kebocoran data visual antar akun.
- **Rekomendasi:** Reset `photoUrl = null; unlockedAchievements = [];`; pertimbangkan method `resetForUser()` yang mengembalikan objek default atau gunakan `copyWith` default; tambahkan unit test.
- **Regression risk:** Rendah.
- **Test case:** unit test: isi semua field → `clear()` → semua kembali default termasuk `photoUrl == null` & `unlockedAchievements.isEmpty`.
- **Effort:** S

### HIK-009 — Misi streak otomatis terpenuhi setiap hari setelah streak ≥ 3
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / Gamifikasi
- **Bukti:** `lib/provider/provider_misi.dart:93-95` (`isStreakDone = currentStreak >= 3`), `:117-125` (misi `streak` menampilkan progress `currentStreak / 3` dan completed `isStreakDone`); klaim per hari via `claimed_missions` date.
- **Root cause:** Kondisi misi hanya melihat angka streak kumulatif, bukan apakah aktivitas hari ini mempertahankan streak atau target spesifik hari ini.
- **Dampak:** Setelah mencapai streak 3 sekali, misi "jaga streak 3 hari" selesai otomatis tiap hari tanpa belajar — XP 20/hari gratis, misi kehilangan makna.
- **Rekomendasi:** Definisikan ulang: misi selesai bila `last_study_date == today && current_streak >= 3` (atau target "pertahankan streak" berjenjang), atau jadikan pencapaian sekali unlock; sinkronkan teks misi di i18n.
- **Regression risk:** Perlu update teks & ekspektasi pengguna; uji tanggal pergantian hari/timezone.
- **Test case:** unit test tanggal: streak 5 & `last_study_date` kemarin → misi belum selesai; setelah aktivitas hari ini → selesai; streak 2 → belum.
- **Effort:** S

### HIK-010 — `claimMission` tidak atomik (risiko double XP / XP hilang)
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / Data
- **Bukti:** `lib/layanan/firebase_data_service.dart:352-384` (`docRef.get()` → jika belum ada → `docRef.set(...)` → `await addXp(uid, xpReward)`); `addXp` transaksi terpisah di `:96-122`; `MissionProvider.claimMission` (`provider_misi.dart:132-156`) mengandalkan return `> 0`.
- **Root cause:** Cek-lalu-tulis klaim misi dan penambahan XP berada di luar satu transaksi Firestore.
- **Dampak:** Dua permintaan klaim bersamaan (double tap/device) bisa membaca `not exists` keduanya → `set` saling timpa tapi `addXp` terpanggil dua kali → XP dobel. Sebaliknya jika `addXp` gagal (offline/rules), misi tercatat claimed tetapi XP tidak masuk.
- **Rekomendasi:** Bungkus dalam satu `runTransaction`: baca dokumen klaim + dokumen user; jika klaim belum ada, tulis klaim dan update `xp/level` sekaligus. Atau gunakan `create()` (gagal jika sudah ada) dalam transaksi yang sama dengan `addXp`.
- **Regression risk:** Transaksi Firestore butuh semua read sebelum write; uji dengan emulator; perubahan concurrent-safe.
- **Test case:** emulator/integration: dua klaim paralel → XP hanya bertambah sekali; simulasi addXp gagal → tidak ada dokumen klaim tersimpan.
- **Effort:** M

### HIK-011 — Baca progres menulis ke DB & membaca dokumen user berkali-kali
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / Performa / Biaya
- **Bukti:** `lib/layanan/layanan_progres.dart:13-44` (`getProgress` memanggil `getAndUpdateStreak()` tanpa `forceActivity`); `:98-163` (jika `last_study_date` bukan hari ini/kemarin → `updateStreak(uid, '', 0, best)`, yaitu **write saat read**); `lib/provider/provider_profil.dart:76-80` (`getUser`, `getStreak` → getUser lagi, `getQuizStats`, `getProgress` → getUser lagi + `getQuizStats` lagi + streak); `lib/layanan/firebase_data_service.dart:252-254` (`getStreak` = `getUser`).
- **Root cause:** `getProgress` dirancang sebagai mutator (streak) sekaligus reader; `ProfileProvider` memanggil API yang tumpang tindih.
- **Dampak:** Membuka Profil/Progres memicu hingga 3× baca dokumen user yang sama + 2× scan `quiz_history` penuh (HIK-012) + 1× tulis streak saat read; pengguna offline / rules ketat bisa error; biaya Firestore naik; race condition streak.
- **Rekomendasi:** Pisahkan `computeStreak()` (fungsi murni dari data) dan `recordStudyActivity()` (tulis hanya saat aksi belajar/kuis); `loadProfileData` ambil dokumen user sekali lalu hitung streak/level/stats dari objek yang sama; `getProgress` jangan panggil `getQuizStats` bila pemanggil sudah punya.
- **Regression risk:** Perlu memastikan streak tetap reset benar di tampilan; uji tanggal & lintas timezone.
- **Test case:** spy fake service: memanggil `getProgress()` tidak melakukan write & hanya 1 read user; `loadProfileData()` ≤ 1 read user + 1 read quiz stats; unit test streak pure function untuk hari ini/kemarin/lampau.
- **Effort:** M

### HIK-012 — `getQuizStats` & `getQuizHistory` tanpa limit (overfetch)
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Performa / Biaya
- **Bukti:** `lib/layanan/firebase_data_service.dart:181-223` (`getQuizStats` `.get()` seluruh `quiz_history`, loop semua dokumen); `:225-246` (`getQuizHistory` `.orderBy('created_at', descending: true).get()` tanpa `.limit()`; juga memutasi map untuk mengubah `Timestamp` → ISO string); pemanggil: `provider_profil.dart:79`, `layanan_progres.dart:27`, `provider_misi.dart:82`.
- **Root cause:** Statistik dihitung ulang dari seluruh riwayat di klien setiap kali dibutuhkan; tidak ada paginasi atau agregat.
- **Dampak:** Biaya baca Firestore tumbuh linear dengan jumlah kuis; latensi layar Profil/Progres/Beranda meningkat; memori naik; riwayat tak terbatas memperlambat `MissionProvider.loadMissions` setiap Beranda dibuka.
- **Rekomendasi:** Simpan agregat (total kuis, high per tipe) di dokumen user atau dokumen stats terpisah yang diupdate atomik saat kuis selesai; `getQuizHistory` beri `limit(20)` + pagination (`startAfter`); jangan mutasi map data mentah, buat map baru.
- **Regression risk:** Butuh migrasi data agregat; sinkronisasi agregat bisa drift → sediakan recompute berkala/ admin.
- **Test case:** seed 500 riwayat → `getQuizStats` tetap ≤1 read dokumen stats; `getQuizHistory` mengembalikan maksimal N dan halaman berikutnya; test map tidak termutasi.
- **Effort:** M–L

### HIK-013 — Splash menunggu 4 detik tetap
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** UX / Performa
- **Bukti:** `lib/layar/layar_splash.dart:49` (`_navTimer = Timer(Duration(seconds: 4), ...)`); animasi hanya 1,5 detik (`:33-36`); route hanya ditentukan setelah timer habis (`:50-85`).
- **Root cause:** Splash delay hardcoded tanpa menunggu proses async yang nyata (Firebase/session sudah tersedia lebih cepat).
- **Dampak:** Setiap cold start (termasuk pengguna yang sudah login) terasa lambat 4 detik; menggerus retensi; waktu tunggu tidak proporsional di perangkat cepat.
- **Rekomendasi:** Jalankan inisialisasi/penentuan route paralel dengan animasi; navigasi begitu animasi minimum selesai (~1–1,5 detik) dan data sesi siap; pertimbangkan `Future.wait` + timeout.
- **Regression risk:** Pastikan splash tidak berkedip sebelum `AuthProvider` siap; uji cold/warm start.
- **Test case:** widget test dengan fake auth sudah login → navigasi ke `TataUtama` dalam ≤1,5 detik (pump); tes belum login → ke layar onboarding.
- **Effort:** S

### HIK-014 — Login Google/Apple tidak dipakai UI; kode & dependency mati
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Tech debt / Auth
- **Bukti:** `lib/layanan/firebase_auth_service.dart:86-134` (`signInWithGoogle`, `signInWithApple`), `lib/provider/provider_autentikasi.dart:76-104`; tidak ada tombol/pemanggilan di `lib/layar/masuk.dart` atau layar lain (grep `loginWithGoogle|loginWithApple` hanya di provider); dependency `google_sign_in`, `sign_in_with_apple` di `pubspec.yaml:52-53`; `firebase_storage` (`:59`), `google_fonts` (`:39`), `tutorial_coach_mark` (`:56`) tidak diimpor di `lib/`; `sqflite`/`crypto`/`path` hanya di `database_helper.dart` mati.
- **Root cause:** Fitur sosial login direncanakan tetapi tidak pernah diaktifkan; dependency left-over.
- **Dampak:** Kode mati & dependency menambah ukuran build, risiko keamanan (kode auth tidak teruji), membingungkan apakah fitur didukung; iOS tanpa entitlement Apple Sign In (HIK-033) memperburuk.
- **Rekomendasi:** Putuskan produk: (a) hapus kode + dependency Google/Apple bila tidak dipakai, atau (b) implementasikan tombol + entitlement + uji; hapus `google_fonts`, `firebase_storage` (jika foto tidak via Storage), `tutorial_coach_mark`, `sqflite`, `crypto`, `path` bila tidak dipakai. Rapikan `pubspec.yaml`.
- **Regression risk:** Rendah bila dipastikan tidak ada referensi; regenerasi lockfile.
- **Test case:** `grep` tidak ada import paket terhapus; `flutter pub get && flutter analyze` 0 error; build APK size turun (catat baseline).
- **Effort:** S–M

### HIK-015 — Audio pelafalan kana selalu lewat TTS, file audio tidak pernah diputar
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / Perf
- **Bukti:** `lib/layanan/layanan_audio.dart:64-102`: untuk path karakter, `char = getCharFromAudioPath(path)` → `char` selalu terisi → `if (char.isNotEmpty)` → `_tts.speak(char)`; cabang pemutaran file (baris 82-90) hanya tercapai untuk SFX (`audio/correct.wav` dsb). `assets/audio/` hanya berisi `wrong.wav`, `win.wav`, `correct.wav` (tidak ada mp3 kana).
- **Root cause:** Logika deteksi "ini file vs karakter" keliru; `effectiveAudioPath` pada data karakter menunjuk ke mp3 yang tidak ada, tetapi alih-alih gagal ke fallback, kode selalu memilih TTS.
- **Dampak:** Pelafalan bergantung pada TTS perangkat (kualitas & ketersediaan berbeda-beda, tidak bisa diandalkan offline); niat menyediakan rekaman audio kana tidak terwujud; `AudioPlayer` `_audioPlayer` tidak pernah memutar file karakter.
- **Rekomendasi:** Tentukan prioritas: coba putar aset file audio karakter terlebih dahulu (jika ada), fallback ke TTS bila aset tidak ada atau gagal; tambahkan file audio kana atau perbaiki `effectiveAudioPath` agar sesuai asset yang ada; unit test pemilihan jalur audio.
- **Regression risk:** Perlu memastikan `AudioPlayer` siap dan tidak bertabrakan dengan SFX; uji di perangkat tanpa TTS Jepang.
- **Test case:** unit test `playAudio` memilih file asset untuk karakter yang punya file; fallback TTS saat file tidak ada; test SFX tetap lewat `_sfxPlayer`.
- **Effort:** S–M

### HIK-016 — Firestore/Storage security rules tidak ada di repo
- **Severity:** P2 · **Confidence:** Unverified · **Kategori:** Keamanan
- **Bukti:** `firebase.json` hanya berisi konfigurasi `flutter`; tidak ada `firestore.rules`, `storage.rules`, `.firebaserc`, atau konfigurasi deploy di repo (listing root & grep).
- **Root cause:** Rules dikelola di Firebase Console atau belum pernah dibuat; tidak ada source of truth di repo.
- **Dampak:** Tidak dapat diverifikasi dari kode apakah pengguna bisa membaca/menulis data pengguna lain. Dengan model data saat ini (semua data di `users/{uid}` + subkoleksi), rules yang longgar berarti siapa pun dapat membaca/menghapus seluruh data atau memanipulasi XP/leaderboard. Ini temuan dengan risiko terbesar yang belum terverifikasi.
- **Rekomendasi:** Ekspor rules produksi ke repo, tambahkan config `firestore`/`storage` di `firebase.json`; tulis rules least-privilege (user hanya akses dokumennya; leaderboard via proyeksi publik; validasi tipe & rentang field; tolak update XP langsung dari client jika bisa dipindah ke server); tambahkan Firebase Emulator rules unit test di CI.
- **Regression risk:** Rules ketat dapat memutus fitur yang sekarang menulis langsung dari client (XP, progres, klaim misi) → siapkan jalur server/Cloud Function atau sesuaikan rules per field.
- **Test case:** test suite emulator: user A tidak bisa read/write `users/{B}`; tidak bisa list `users`; tidak bisa set `xp` sembarang; hanya bisa menulis `quiz_history` miliknya dengan skema valid.
- **Effort:** M

### HIK-017 — `Firebase.initializeApp` tanpa try/catch & tanpa global error boundary
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Keandalan
- **Bukti:** `lib/main.dart:18-64` — `await Firebase.initializeApp(options: ...)` (`:23`) tanpa `try/catch`; `runApp` (`:64`) tidak dibungkus error boundary; tidak ada `FlutterError.onError`/`PlatformDispatcher.instance.onError` (grep 0).
- **Root cause:** Inisialisasi dianggap selalu sukses; tidak ada fallback UI.
- **Dampak:** Jika Firebase gagal init (konfigurasi/platform salah, layanan Google Play bermasalah, file config rusak), aplikasi tetap di layar kosong/putih tanpa pesan; error lain di widget tree hanya red screen di debug, di produksi tidak terlihat/terlaporkan.
- **Rekomendasi:** Bungkus `Firebase.initializeApp` dengan try/catch → tampilkan layar error ramah + opsi coba lagi; pasang global error handlers; integrasikan crash reporting (HIK-045).
- **Regression risk:** Rendah.
- **Test case:** widget test dengan `Firebase.initializeApp` melempar error → muncul layar error (bukan crash); test handler terpanggil.
- **Effort:** S

### HIK-022 — Reset sandi: keyboard menutup form & gradien hardcode
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** UI/UX / Bug
- **Bukti:** `lib/layar/reset_sandi.dart:97` (`resizeToAvoidBottomInset: false`), `:146,180,197,226` (`Spacer`), `:101` (`decoration: BoxDecoration(gradient: AppColors.backgroundGradient)`), `:68` (`backgroundColor: AppColors.primaryGreen`), `:426` (`Colors.white`); `AppColors.backgroundGradient` hanya hijau solid (HIK-024).
- **Root cause:** Layout auth memakai `Spacer` di Column non-scrollable dengan resize dimatikan; warna hardcode tidak memakai `context.hiKata`.
- **Dampak:** Saat keyboard terbuka, field/button bisa tertutup dan tidak bisa di-scroll; di mode gelap layar tetap hijau terang dengan teks putih; kontras & konsistensi rusak.
- **Rekomendasi:** Aktifkan `resizeToAvoidBottomInset: true` (default), bungkus dengan `SingleChildScrollView`/`LayoutBuilder`, ganti warna dengan token tema (`colors.backgroundGradient`/`primaryGreen`) dan tambahkan varian dark; uji dengan keyboard & text scale.
- **Regression risk:** Rendah; uji layar kecil 320×568.
- **Test case:** widget test dengan `viewInsets` keyboard → tombol kirim masih terlihat & dapat di-tap; golden test dark mode.
- **Effort:** S

### HIK-023 — Validasi email lemah, tanpa verifikasi email, error mentah
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Keamanan / UX Auth
- **Bukti:** `lib/layar/masuk.dart:247` (validasi hanya `!value.contains('@')`); `lib/provider/provider_autentikasi.dart:52,70,88,106,132` (`_errorMessage = e.toString().replaceAll('Exception: ', '')`); tidak ada pemanggilan `sendEmailVerification`/cek `emailVerified` di `lib/` (grep 0).
- **Root cause:** Validator manual minimalis; error Firebase diteruskan mentah (bahasa Inggris teknis).
- **Dampak:** Email tidak valid lolos (mis. `a@`), akun dibuat dengan email tidak terverifikasi (tidak bisa verifikasi kepemilikan/reset aman), pesan error campur bahasa & membingungkan.
- **Rekomendasi:** Gunakan validasi email properly (regex/validator atau `EmailAddress`), kirim verifikasi setelah daftar dan blokir fitur sensitif sampai terverifikasi (opsional bertahap), map `FirebaseAuthException.code` ke pesan i18n; jangan tampilkan `e.toString()`.
- **Regression risk:** Alur verifikasi menambah langkah onboarding; sediakan "kirim ulang email".
- **Test case:** unit test validator (valid/invalid umum); widget test login salah menampilkan pesan sesuai locale; test verifikasi email terkirim.
- **Effort:** M

### HIK-024 — Gradien no-op & light theme tanpa `textTheme`
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** UI / Tema
- **Bukti:** `lib/tema/tema_aplikasi.dart:189-194` (`backgroundGradient` colors `[0xFF2E9E5B, 0xFF2E9E5B]` identik); `:196-200` (`cardGradient` putih statis); `:136-146` (`AppThemes.light` tidak punya `textTheme`, berbeda dari dark `:160-168`).
- **Root cause:** Token warna terang tidak dilengkapi; gradient placeholder.
- **Dampak:** Latar terang tampak datar (tidak sesuai desain gradien); `cardGradient` yang memakai putih tidak cocok di dark; teks di light theme mengandalkan default Material yang bisa berkontras buruk di atas hijau; inkonsistensi visual antar mode.
- **Rekomendasi:** Definisikan `HiKataColors.light.backgroundGradient` dan token gradient per mode; tambahkan `textTheme` untuk light (atau gunakan `colorScheme` lengkap); ganti pemakaian `AppColors.cardGradient` dengan `colors`; audit kontras (WCAG AA) untuk teks di atas hijau.
- **Regression risk:** Perubahan tampilan luas → screenshot/golden test sebelum-sesudah.
- **Test case:** golden test light & dark untuk layar utama; test kontras token (rasio ≥4.5:1 untuk teks normal).
- **Effort:** S–M

### HIK-029 — Unlock level tidak tercermin di UI sampai keluar-masuk layar
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / UX
- **Bukti:** `lib/layar/kuis/layar_hasil_kuis.dart:58-81` (`handleQuizSubmission` → `profileProv.refresh()`); `lib/layanan/layanan_progres.dart:80-94` (update `hiragana_level`/`katakana_level`); `lib/layar/pembelajaran/layar_hiragana.dart:33,43-47` (`_loadUnlockedLevels` hanya di `initState`), `:243-250` (`onGoToNextLevel` hanya `_tabController.animateTo(levelIndex + 1)`); `lib/layar/pembelajaran/layar_katakana.dart:25,34,43-46,238-242` (pola sama).
- **Root cause:** State `_unlockedLevels` lokal layar hanya diinisialisasi sekali; callback pindah tab tidak memuat ulang state dari server/provider.
- **Dampak:** Setelah lulus kuis level (dialog "level terbuka" muncul) dan menekan lanjut, tab level berikutnya masih menampilkan `TampilanLevelTerkunci`. Pengguna harus keluar dan membuka ulang layar; persepsi "unlock tidak berfungsi".
- **Rekomendasi:** Panggil `_loadUnlockedLevels()` di `onGoToNextLevel` sebelum/sambil `animateTo`, atau simpan `unlockedHiraganaLevels/KatakanaLevels` di `ProfileProvider` dan rebuild via `context.watch`; pastikan `Navigator.push` hasil `true` memicu reload.
- **Regression risk:** Pastikan tidak ada race: reload selesai sebelum tab build atau tampilkan loading singkat; test widget alur lulus kuis → level berikut terbuka.
- **Test case:** widget test: mulai level 1 (hanya tab 1 terbuka), selesaikan kuis lulus → tab 2 tidak lagi terkunci tanpa restart layar; test gagal (<80%) tetap terkunci.
- **Effort:** S

### HIK-031 — Ulasan pengalaman: sukses palsu, email hardcode, tag tidak stabil
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / i18n / Privasi
- **Bukti:** `lib/layar/layar_pengalaman.dart:72-139`: `try { if (await canLaunchUrl(...)) { await launchUrl(...); } } catch (_) {}` (`:92-96`) lalu selalu `prefs.setInt/String('review_*')` (`:98-101`) dan `showDialog` "terima kasih" (`:110-138`); body/subjek email hardcode Bahasa Indonesia (`:77-90`); `review_tag` menyimpan string hasil terjemahan (`:101`); `_loadLastReview` akses `context.t` sebelum await (`:37-47`); `_deleteReview` (`:49-62`) dan `_editReview` (`:64-70`) bisa `setState` setelah dispose tanpa cek `mounted`.
- **Root cause:** Hasil `launchUrl` diabaikan; ulasan hanya disimpan lokal tapi UX menyatakan terkirim; teks email tidak memakai i18n; tag disimpan dalam bentuk label.
- **Dampak:** Pengguna mengira ulasan terkirim padahal aplikasi email gagal/tidak ada → umpan balik hilang; di mode EN email tetap Indonesia; setelah ganti bahasa, tag lama tetap di bahasa sebelumnya; risiko exception setState after dispose.
- **Rekomendasi:** Cek boolean hasil `launchUrl`/`canLaunchUrl`; hanya simpan & tampilkan sukses jika benar-benar terkirim, jika tidak tampilkan pesan error + opsi salin; kirim ke backend/Formspree/Firestore bila ingin andal; gunakan i18n untuk email; simpan key tag (mis. `fun`) bukan label; tambah `if (!mounted) return` setelah await.
- **Regression risk:** Perubahan alur ulasan; pastikan tidak memblokir pengguna tanpa aplikasi email.
- **Test case:** mock url_launcher gagal → dialog error (bukan sukses), prefs tidak tersimpan; sukses → tersimpan; ganti locale → tag tetap benar; widget test dispose cepat tanpa exception.
- **Effort:** S–M

### HIK-032 — Kamus: `FlutterTts` ketiga, tooltip hardcode, pencarian minim, dispose kurang
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Bug / i18n / Performa
- **Bukti:** `lib/layar/kamus/layar_kamus.dart:16` (`final FlutterTts _flutterTts = FlutterTts();`), `:26-34` (`setLanguage('ja-JP')`, `speechRate 0.5`, `speak`), `:37-41` (dispose hanya `_flutterTts.stop()`, tanpa `await`); `:226` tooltip hardcode `'Dengarkan'`; `:48-55` pencarian hanya `.toLowerCase().contains` pada jepang/romaji/arti; `layanan_audio.dart:12` dan `layanan_pelafalan.dart` masing-masing punya TTS sendiri.
- **Root cause:** Layar Kamus membuat engine TTS sendiri alih-alih memakai `PronunciationService`; string tooltip tidak masuk i18n; pencarian tidak dinormalisasi.
- **Dampak:** Tiga instance TTS (resource native berat, perilaku/kecepatan beda: 0.5 vs 0.38), potensi kebocoran engine saat layar ditutup, tooltip tetap Indonesia di mode EN, pencarian tidak menemukan variasi (arger, huruf besar/kecil di tengah kata, romaji dengan tanda hubung).
- **Rekomendasi:** Hapus `FlutterTts` lokal, panggil `PronunciationService.speak(text)`; masukkan tooltip ke i18n; normalisasi query (trim, lowercase, hapus diakritik/macron opsional) dan debounce; `dispose` controller & hentikan audio; pertimbangkan `await _flutterTts.stop()` bila tetap.
- **Regression risk:** Rendah; pastikan `PronunciationService` bisa dipanggil berulang.
- **Test case:** widget test Kamus locale EN menampilkan tooltip EN; static test tidak ada `FlutterTts` di layar; test pencarian "ka" menemukan entri.
- **Effort:** S

### HIK-034 — Karakter dianggap "learned" hanya karena kartu di-tap
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** Logika Bisnis / Gamifikasi
- **Bukti:** `lib/widget/belajar/konten_grup.dart:222-234` (`KartuHuruf.onTap` → `PronunciationService.speak(c.character)` → `await ProgressService.markCharacterAsLearned(c.character)` → `_loadLearnedChars()` → `widget.onCharTap(c)` membuka sheet detail); `lib/layanan/layanan_progres.dart:165-191` (insert `learned_characters`, hitung ulang persen, `addXp(uid, 5)`); `konten_grup.dart:239-246` (kuis siap jika semua karakter grup learned); `provider_misi.dart:74-75` (misi lesson dari `hasLearnedCharacterOn`).
- **Root cause:** Tap kartu dirancang sebagai "buka detail" sekaligus menandai learned; tidak ada aksi eksplisit "tandai sudah hafal" atau verifikasi kuis/flashcard.
- **Dampak:** Sekali tap untuk mendengar suara/lihat detail langsung menaikkan progres, memberi +5 XP, menyelesaikan misi harian lesson, dan membuka syarat kuis — inflasi progres & XP; persentase belajar tidak mencerminkan penguasaan; pengguna bisa "menyelesaikan" level dengan tapping semua kartu tanpa belajar.
- **Rekomendasi:** Pisahkan `viewed` vs `learned`; tandai learned lewat tombol eksplisit di sheet detail ("Saya sudah hafal") atau setelah menyelesaikan flashcard/kuis dengan benar; batasi XP hanya untuk learned baru; sesuaikan `isReady` kuis (mis. minimal skor/aksi learn) dan teks misi.
- **Regression risk:** Perubahan definisi progres dapat menurunkan progres pengguna lama (data `learned_characters` sudah terisi dari tap); pertimbangkan migrasi/flag baru; uji alur belajar & kuis.
- **Test case:** widget test tap kartu → tidak ada penulisan `learned_characters`/XP; tekan aksi "sudah hafal" → bertambah; misi lesson hanya selesai setelah aksi eksplisit.
- **Effort:** M

### HIK-037 — Latihan menulis: coretan tidak memicu repaint, grid hardcode, tanpa validasi
- **Severity:** P2 · **Confidence:** Confirmed (source) · **Kategori:** Bug / Performa / UX
- **Bukti:** `lib/widget/pembelajaran/kanvas_gambar.dart:48-52` (`shouldRepaint` membandingkan `oldDelegate.strokes != strokes`; `list` yang sama dimutasi di `layar_latihan_menulis.dart:24-35` sehingga `old == new` → `false`); `layar_latihan_menulis.dart:37-39` (`_onPanEnd` kosong), `:24-35` (`setState` tiap `onPanUpdate`), `:307` (`_GridPainter.shouldRepaint` selalu `false` → garis grid tidak ikut tema gelap); tidak ada tombol selesai/validasi/simpan (`:185-203` hanya undo & clear).
- **Root cause:** Painter mengandalkan perbandingan referensi list yang di-mutasi in-place; `shouldRepaint` grid hardcode `false`; latihan menulis hanya kanvas bebas tanpa logika penilaian.
- **Dampak:** Coretan baru kemungkinan tidak tampil sampai ada repaint eksternal (resize/buka overlay/tema) — fitur latihan menulis terlihat rusak; rebuild seluruh layar tiap pointer move dapat membuat menulis tersendat di perangkat lemah; grid tidak menyesuaikan mode gelap; tidak ada umpan balik apakah urutan goresan benar.
- **Rekomendasi:** Salin list atau tambah counter revisi (`List<List<Offset>>` diganti instance baru) agar `shouldRepaint` benar; grid `shouldRepaint` bandingkan `lineColor`; gambar coretan aktif di layer terpisah / `RepaintBoundary` & hindari rebuild seluruh halaman (gunakan `ValueNotifier`/`Listenable`); tambahkan tombol "Selesai"/penilaian sederhana (jumlah & arah goresan) bila fitur ingin bernilai belajar; uji visual di perangkat.
- **Regression risk:** Rendah; uji performa drag.
- **Test case:** widget test: drag gesture → `CustomPaint` ter-repaint & jumlah path bertambah; test `DrawingPainter.shouldRepaint` true untuk list baru; golden test grid dark mode.
- **Effort:** S–M

### HIK-038 — Panduan aksara: warna hardcode (dark mode rusak), level selesai hanya karena menutup sheet
- **Severity:** P2 · **Confidence:** Confirmed · **Kategori:** UI/Tema / Logika
- **Bukti:** `lib/layar/pembelajaran/layar_panduan_aksara.dart:30` (`color: AppColors.primaryGreen`), `:166-205` (`_buildStreakBanner` container `color: Colors.white` + teks `AppColors.textPrimary`/`textMuted`), `:189,197`; `lib/widget/belajar/kartu_panduan_aksara.dart:99-110` (`showModalBottomSheet(...).then` → jika state tersedia → `completeScriptGuide(index)` tanpa aksi konfirmasi); `lib/provider/provider_profil.dart:210-224` (`updateScriptGuideLevel`, `addXp(20)`, `loadProfileData`).
- **Root cause:** Warna tema diambil dari konstanta terang; penyelesaian dianggap otomatis begitu sheet ditutup.
- **Dampak:** Banner putih menyilaukan/teks gelap di tema gelap; header hijau terang tidak selaras token dark; pengguna mendapat status "selesai" & 20 XP hanya dengan membuka lalu menutup bottom sheet (bahkan tanpa membaca) — progres tidak bermakna.
- **Rekomendasi:** Pakai `context.hiKata` untuk semua warna (termasuk header/banner); tambahkan tombol eksplisit "Tandai selesai" di sheet atau ceklis syarat; jangan otomatis complete di `.then`; uji dark mode.
- **Test case:** golden dark mode panduan aksara; widget test buka lalu tutup sheet tanpa tekan selesai → `scriptGuideLevel` tidak berubah; tekan selesai → naik + XP 20.
- **Effort:** S

---

## C. P3 — Tech Debt, i18n, Aksesibilitas & Minor

### HIK-018 — String hardcoded di banyak layar
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** i18n
- **Bukti:** `lib/layar/pembelajaran/dasbor_belajar.dart:421` (`'Progres'`), `lib/layar/pembelajaran/layar_hiragana.dart:139` (`"+10 XP"`), `lib/layar/pembelajaran/layar_katakana.dart:137` (`"+10 XP"`), `lib/layar/kamus/layar_kamus.dart:226` (`'Dengarkan'`), `lib/layar/layar_papan_peringkat.dart:197` (`'Level $level'`), `lib/layar/layar_pengalaman.dart:77-90` (subjek/body email), `lib/layanan/layanan_notifikasi.dart:119-121,156-157` (nama/deskripsi channel), `lib/layar/tata_utama.dart` (label nav).
- **Root cause:** i18n slang ditambahkan belakangan; string lama tidak dimigrasikan.
- **Dampak:** Pengguna EN melihat teks ID; mudah hilang saat refactor; tidak bisa dilokalisasi.
- **Rekomendasi:** Inventaris string hardcoded (grep `Text('`), pindahkan ke JSON id/en, regenerate slang, ganti dengan `context.t.*`; tambah lint/review checklist.
- **Regression risk:** Rendah; pastikan pluralisasi/parameter sesuai.
- **Test case:** widget test locale `en` pada tiap layar utama tidak mengandung teks ID umum; grep raw string di CI.
- **Effort:** M

### HIK-019 — Helper tes notifikasi (`showTestNow`, `showTestScheduled`) di kode produksi
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Tech debt
- **Bukti:** `lib/layanan/layanan_notifikasi.dart:195-243` (komentar "Helper TES (hapus sebelum rilis)").
- **Root cause:** Kode debug lupa dihapus.
- **Dampak:** Kode mati di produksi, memicu `requestPermissions()` bila dipanggil; membingungkan; permission prompt tak terduga.
- **Rekomendasi:** Hapus atau pindahkan ke file khusus test (`@visibleForTesting` / kDebugMode, tidak di-ship). 
- **Regression risk:** Rendah.
- **Test case:** grep method tidak ada di `lib/`; `flutter analyze` bersih.
- **Effort:** S

### HIK-020 — Kebersihan repo, tes untracked, README template, tanpa CI
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Repo hygiene
- **Bukti:** Root: `audit_strings.txt` (908.031 B), `audit_strings2.txt` (0 B), `audit_widgets_text.txt` (0 B), `audit_text_single.txt`, `audit_ui_strings.txt`, `original_progres.dart` (29.798 B), `test_tutorial.dart` (262 B), `design_mockups.html` (58.516 B); `README.md` masih template Flutter; `test/` untracked (git status); tidak ada `.github/`; `android/build/reports/problems/problems-report.html` ter-track dan modified.
- **Root cause:** Artefak eksperimen/audit dibiarkan di root; repo tidak pernah dirapikan.
- **Dampak:** Clone membengkak, search/IDE lambat, risiko file berisi data/string internal ter-commit; onboarding kontributor bingung; tes berharga tidak masuk git (hilang bila reset).
- **Rekomendasi:** Pindahkan artefak ke `docs/archive/` atau hapus; tambah `.gitignore` untuk build/report/audit sementara; track `test/` (setelah bersih); tulis README nyata; tambah workflow CI (`flutter analyze`, `flutter test`).
- **Regression risk:** Rendah; pastikan tidak ada file yang dirujuk kode (`test_tutorial.dart` tidak diimpor lib).
- **Test case:** clone bersih → `flutter pub get && flutter analyze && flutter test` lulus; `git status` bersih setelah setup.
- **Effort:** S–M

### HIK-021 — Aksesibilitas: font 10–11,5px, tombol 38×38, GestureDetector tanpa semantik
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Aksesibilitas
- **Bukti (contoh):** fontSize kecil: `lib/layar/tata_utama.dart:136`, `lib/layar/pembelajaran/layar_hiragana.dart:177,182`, `lib/layar/tujuanbelajar.dart:303,314`, `lib/layar/alasan_beranda.dart:233`, `lib/layar/pembelajaran/layar_panduan_aksara.dart:196`, `lib/layar/layar_profil.dart:328`, `lib/layar/reset_sandi.dart:285,424`, `lib/layar/layar_pengalaman.dart:465`, `lib/widget/tema/pemilih_mode_tema.dart:59`, `lib/widget/progres/kartu_streak_progres.dart:60,80`, `lib/widget/progres/kartu_progres_persen.dart:74,89`; tombol 38×38: `lib/layar/tentang/layar_tentang_aplikasi.dart:30-31`, `lib/layar/pembelajaran/layar_panduan_aksara.dart:91-92`; `GestureDetector` untuk tombol/nav: `lib/widget/umum/tombol_lanjut.dart:44`, `lib/widget/umum/tombol_gradient.dart:52`, `lib/widget/tema/pemilih_mode_tema.dart:30`, `lib/layar/pembelajaran/layar_hiragana.dart` (back button); `TabBar` height 36 (beberapa layar).
- **Root cause:** Ukuran dikunci manual (fontSize literal) tanpa skala tipografi/tema aksesibilitas; tombol kustom memakai `GestureDetector`/container, bukan `IconButton`/`Semantics`.
- **Dampak:** Sulit dibaca (target proyek: min 13px; WCAG), target sentuh <44–48dp sulit di-tap, pembaca layar tidak mengumumkan tombol/navigasi; textScale pengguna besar bisa memotong layout karena ukuran fixed.
- **Rekomendasi:** Terapkan skala tipografi minimum 13–14px untuk body & gunakan `TextTheme`; jadikan semua target sentuh ≥44×44 (lebih baik 48×48) dengan `IconButton`/`InkWell` + `Semantics(button:true, label:)`; dukung `MediaQuery.textScaler`; uji dengan TalkBack/VoiceOver dan text scale 2.0.
- **Regression risk:** Perubahan visual luas; lakukan per layar dengan golden test.
- **Test case:** widget test `textScaleFactor 2.0` tidak overflow di layar utama; `meetsGuideline(androidTapTargetGuideline)` / `labeledTapTargetGuideline`; audit semantics tree untuk tombol kustom.
- **Effort:** M–L

### HIK-025 — Formula level XP berbeda (kode hidup vs dead code)
- **Severity:** P3 · **Confidence:** Likely · **Kategori:** Tech debt / Data
- **Bukti:** Kode hidup `lib/layanan/firebase_data_service.dart:96-122` (`while (newXp >= newLevel * 100) { newLevel++; }` → ambang kumulatif 100, 200, 300, …); dead code `lib/database/database_helper.dart:310-315` (`if (xp >= 1000) return 5; if (xp >= 500) return 4; if (xp >= 250) return 3;`).
- **Root cause:** Dua implementasi aturan level tidak pernah disatukan saat migrasi.
- **Dampak:** Saat ini hanya kode hidup yang dipakai, jadi dampak runtime nol; tetapi dokumentasi/spec ambigu dan berisiko salah jika ada migrasi/implementasi ulang (mis. badge, leaderboard).
- **Rekomendasi:** Tetapkan formula resmi (mis. threshold 100, 200, 300 → level = floor(sqrt(xp/100))+1 atau sesuai produk), satukan dalam satu `LevelCalculator` dengan unit test; hapus dead code.
- **Regression risk:** Rendah; jika mengubah formula, XP lama perlu kompatibilitas.
- **Test case:** tabel XP→level: 0→1, 99→1, 100→2, 199→2, 200→3, 300→4 (sesuai spec).
- **Effort:** S

### HIK-030 — Label "+10 XP" di header vs aktual +5 XP
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Bug copy / Trust
- **Bukti:** `lib/layar/pembelajaran/layar_hiragana.dart:139` & `lib/layar/pembelajaran/layar_katakana.dart:137` (`"+10 XP"` di header progress); `lib/layanan/layanan_progres.dart:188` (`addXp(uid, 5)` per karakter baru); XP kuis 20/30 (`layanan_progres.dart:74-78`).
- **Root cause:** Teks statis tidak mengikuti aturan XP di service.
- **Dampak:** Ekspektasi pengguna tidak sesuai (merasa dirugikan 5 XP tiap karakter); inkonsistensi gamifikasi.
- **Rekomendasi:** Jadikan reward satu sumber (konstanta/enum `XpRules`), tampilkan `+${XpRules.characterLearned} XP` atau hilangkan label jika merujuk hal lain; i18n.
- **Regression risk:** Rendah.
- **Test case:** test bahwa teks header memakai konstanta yang sama dengan nilai `addXp`; widget test menampilkan "+5 XP".
- **Effort:** S

### HIK-036 — "Skor tertinggi" membandingkan skor mentah lintas jumlah soal
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Bug / Data
- **Bukti:** `lib/layanan/firebase_data_service.dart:189-212` — `if (score > overallHigh) overallHigh = score;` dan per tipe serupa, tanpa membandingkan `score / total`; jumlah soal berbeda antar mode (kuis level vs kosakata vs latihan cepat 10 soal / level 10?; `layar_kuis_kosakata.dart:57` `take(10)`); nilai `*_high` kemudian dipakai `ProfileProvider` (`provider_profil.dart:79`, field `hiraganaHigh` dll).
- **Root cause:** Skor disimpan sebagai pasangan `score,total` tetapi agregasi mengabaikan `total`.
- **Dampak:** Skor 10/20 dianggap lebih tinggi dari 9/10; statistik & badge/peringkat tidak adil; jika tampilan `x/10` bercampur, membingungkan.
- **Rekomendasi:** Bandingkan persentase (`score/total`) untuk rekor, simpan juga pasangan `score,total` terbaik untuk ditampilkan; atau standarkan jumlah soal per mode. Update tampilan profil agar menampilkan `benar/total`.
- **Regression risk:** Perlu migrasi nilai lama di dokumen (jika ada) atau recompute dari history.
- **Test case:** unit test `getQuizStats` dengan entri `{score:10,total:20}`, `{score:8,total:10}` → high = 8/10 (80%), bukan 10.
- **Effort:** S

### HIK-039 — Layar Tentang: future dibuat di `build`, tombol 38×38
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Performa / A11y
- **Bukti:** `lib/layar/tentang/layar_tentang_aplikasi.dart:265-266` (`FutureBuilder<PackageInfo>(future: PackageInfo.fromPlatform(), ...)` di dalam build), `:27-32` (GestureDetector back 38×38), `:238-239` (ikon 36×36), `:137` (fontSize 12).
- **Root cause:** Future dipanggil di method build sehingga setiap rebuild memulai platform channel baru; ukuran tombol manual.
- **Dampak:** Rebuild (mis. rotasi/tema) memicu query ulang & flicker; tombol kecil sulit di-tap; aksesibilitas kurang.
- **Rekomendasi:** Cache future di `initState` (StatefulWidget) atau ambil versi via provider; ganti back button dengan `IconButton` 48×48 ber-semantics; naikkan font min 13.
- **Regression risk:** Rendah.
- **Test case:** rebuild parent tidak memanggil `PackageInfo.fromPlatform` lagi (fake/mock); guideline tap target lulus.
- **Effort:** S

### HIK-040 — Nama aplikasi tidak konsisten antar platform & teks
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Brand / Platform
- **Bukti:** Android `android:label="HI Kata"` (`AndroidManifest.xml:10`); iOS `CFBundleDisplayName` = `Hikata` dan `CFBundleName` = `hikata` (`ios/Runner/Info.plist:9-18`); splash/teks "HI Kata" (`layar_splash.dart` area logo); email review `'Ulasan Pengguna Aplikasi HI Kata'` (`layar_pengalaman.dart:87`); README `# hikata`; package `ppkd_b6`.
- **Root cause:** Nama produk berubah/berevolusi tanpa standardisasi konfigurasi platform.
- **Dampak:** Nama di home screen Android vs iOS berbeda; membingungkan pengguna & materi promosi; pencarian/identitas merek lemah; package name internal tidak terkait produk.
- **Rekomendasi:** Tetapkan satu nama tampilan (mis. "HI Kata") dan samakan di label Android, `CFBundleDisplayName` iOS, judul aplikasi/onboarding, email, README; pertimbangkan rename package (`ppkd_b6`) di masa depan dengan hati-hati (berdampak import & Firebase app id); tambahkan checklist rilis platform.
- **Regression risk:** Rename package besar-besaran berisiko; cukup samakan display name dulu.
- **Test case:** static check label Android & Info.plist sama; golden/screenshot splash menampilkan nama yang benar.
- **Effort:** S

### HIK-041 — Notifikasi: zona waktu hardcode, exact alarm rapuh, `cancelAll` hanya id 101
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Bug / Notifikasi / Platform
- **Bukti:** `lib/layanan/layanan_notifikasi.dart:27` (`tz.setLocalLocation(tz.getLocation('Asia/Jakarta'))`); `:111-135` dan `:174-188` memakai `AndroidScheduleMode.exactAllowWhileIdle`; `:247-255` `cancelAll()` hanya `cancel(id: 101)` (tidak 102/103/998/999); `main.dart:29` memanggil `scheduleInactivityReminder` tiap start & setiap `resumed` (`main.dart:31-42`) yang menjadwalkan ulang 102/103 setiap kali app dibuka/di-resume.
- **Root cause:** Asumsi pengguna selalu WIB; jadwal exact tanpa cek izin `SCHEDULE_EXACT_ALARM` (Android 12+ bisa dicabut/ditolak; `USE_EXACT_ALARM` dibatasi kebijakan Play); `cancelAll` tidak meng-cancel semua id.
- **Dampak:** Pengguna di luar WIB (mis. WITA/WIT/luar negeri) menerima notifikasi di jam salah; di perangkat yang menolak exact alarm, `zonedSchedule` melempar error yang ditelan → pengingat tidak pernah muncul; mematikan pengingat harian tidak menghapus pengingat inaktivitas/test; reschedule berulang menambah beban & dapat mengganti jadwal yang sedang menunggu.
- **Rekomendasi:** Gunakan zona waktu perangkat (`tz.local` setelah inisialisasi timezone; mis. `flutter_timezone`) atau simpan zona pengguna; gunakan mode inexact (`inexactAllowWhileIdle`) atau cek `canScheduleExactNotifications()` dan minta izin; ubah `cancelAll` memakai `_notificationsPlugin.cancelAll()` atau batalkan semua id yang relevan; pindahkan `scheduleInactivityReminder` ke saat aplikasi background (bukan resume) dan sediakan opsi nonaktif.
- **Regression risk:** Perubahan jadwal notifikasi; uji di perangkat Android 13/14 & iOS.
- **Test case:** unit test dengan TZ berbeda → jam lokal benar; test cancelAll memanggil cancel untuk 101/102/103; integration device: tolak izin exact alarm → fallback inexact tetap menjadwalkan.
- **Effort:** M

### HIK-042 — Statistik SRS ditulis tiap jawaban kuis tetapi tidak pernah dibaca
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Tech debt / Biaya
- **Bukti:** `lib/layar/kuis/layar_kuis.dart:143` (`ProgressService.updateSrsStat(...)`); `lib/layanan/layanan_progres.dart:212-223`; `lib/layanan/firebase_data_service.dart:425-476` (`updateSrsStat` transaksi per jawaban, `getSrsStats`); grep `getSrsStats` di `lib/` hanya definisi/wrapper, tidak ada layar yang memanggil.
- **Root cause:** Fitur SRS (spaced repetition) direncanakan tetapi belum diimplementasikan di UI.
- **Dampak:** Setiap jawaban kuis = 1 transaksi tulis Firestore (biaya + latensi); data menumpuk tanpa manfaat; tidak ada algoritma penjadwalan review.
- **Rekomendasi:** Putuskan: implementasikan review SRS berbasis `srs_stats`, atau hentikan penulisan & hapus koleksi. Jika dipertahankan, batch/tulis saat kuis selesai, bukan per jawaban.
- **Regression risk:** Menghapus data SRS yang ada; jika kelak diimplementasikan, perlu migrasi.
- **Test case:** menjawab kuis tidak menghasilkan write `srs_stats` (jika dipilih hapus); jika diimplementasikan, review screen membaca data & menjadwalkan ulang dengan test.
- **Effort:** S (hapus) / M (implementasi)

### HIK-043 — `AuthProvider` tidak membatalkan subscription `authStateChanges`
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Tech debt / Memori
- **Bukti:** `lib/provider/provider_autentikasi.dart:19-28` (`_authService.authStateChanges.listen(...)` tanpa menyimpan `StreamSubscription`); tidak ada override `dispose()` di kelas.
- **Root cause:** Listener dipasang di constructor tanpa lifecycle.
- **Dampak:** Praktis aman karena provider hidup sepanjang aplikasi, tetapi di test/hot reload/recreate provider, callback dapat memanggil `notifyListeners()` pada objek yang sudah dispose (exception) dan menahan referensi.
- **Rekomendasi:** Simpan subscription sebagai field dan `cancel()` di `dispose()`; tambahkan test.
- **Regression risk:** Rendah.
- **Test case:** unit test: dispose provider → stream event tidak memicu error/listener.
- **Effort:** S

### HIK-044 — 61 info deprecated `package:flutter/material.dart` di `lib/`
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Tech debt / Future upgrade
- **Bukti:** Output `flutter analyze` 89 issues: 0 error, 2 warning (keduanya di `test/_probeC_test.dart`: unused import `dart:typed_data`, `flutter/services.dart`), 87 info; 61 di `lib/` semuanya `'package:flutter/material.dart' is deprecated... use package:material_ui/material_ui.dart` (Flutter 3.50.4); 28 info di `test/`.
- **Root cause:** Flutter 3.50 memperkenalkan paket `material_ui` menggantikan impor `material.dart`; proyek belum migrasi.
- **Dampak:** Saat ini hanya info, tetapi akan menjadi error pada rilis Flutter mendatang; 61 titik import perlu migrasi; warning berisik menutupi masalah nyata di analyzer.
- **Rekomendasi:** Jadwalkan migrasi impor ke `material_ui` (ikuti panduan rilis Flutter) setelah stabil; bersihkan warning test; targetkan `flutter analyze` 0 issue di CI.
- **Regression risk:** Migrasi import bisa menyentuh banyak file; lakukan terpisah dari perubahan fitur.
- **Test case:** `flutter analyze` → "No issues found!"; `flutter test` lulus.
- **Effort:** M

### HIK-045 — Tidak ada crash reporting/analytics produksi
- **Severity:** P3 · **Confidence:** Confirmed · **Kategori:** Observability
- **Bukti:** `pubspec.yaml:30-59` tidak memuat `firebase_crashlytics`, Sentry, atau analytics; error hanya `debugPrint` (`firebase_data_service.dart` dan lainnya); tidak ada `Zone.guarded`/`FlutterError.onError` di `main.dart`.
- **Root cause:** Observability tidak pernah ditambahkan.
- **Dampak:** Error produksi (terutama yang ditelan HIK-003) tidak terlihat; bug dilaporkan pengguna tanpa stack trace; keputusan produk tanpa data.
- **Rekomendasi:** Integrasikan Firebase Crashlytics (selaras project `hi-kata`) atau Sentry; pasang global handlers (`FlutterError.onError`, `PlatformDispatcher.onError`, `runZonedGuarded`); catat error dari service (setelah HIK-003 memperbaiki propagasi); tambahkan analytics minimal untuk funnel belajar jika diizinkan privasi.
- **Regression risk:** Perhatikan privasi/data PII di log (jangan kirim email/nama); siapkan persetujuan bila perlu.
- **Test case:** error buatan di debug → tercatat di Crashlytics/Sentry console (staging); test tidak mengirim PII.
- **Effort:** M

---

## D. Matriks Ringkas (ID · Sev · Conf · Effort)

| ID | Severity | Confidence | Effort | Judul singkat |
|---|---|---|---|---|
| HIK-001 | P1 | Confirmed | S–M | Misi lesson tidak pernah selesai |
| HIK-002 | P1 | Confirmed | M | Foto profil base64 di dokumen user |
| HIK-003 | P2 | Confirmed | M–L | Semua tulis Firestore menelan error |
| HIK-004 | P2 | Confirmed | S | SQLite dead code + SHA-256 tanpa salt |
| HIK-005 | P2 | Confirmed | S | Register lalu ke LoginScreen |
| HIK-006 | P2 | Confirmed | S | Reset password enumeration |
| HIK-007 | P2 | Confirmed | S | Latihan cepat <4 opsi |
| HIK-008 | P2 | Confirmed | S | `ProfileProvider.clear()` tidak lengkap |
| HIK-009 | P2 | Confirmed | S | Misi streak auto-selesai tiap hari |
| HIK-010 | P2 | Confirmed | M | `claimMission` non-atomik |
| HIK-011 | P2 | Confirmed | M | Write saat read + 3× baca user |
| HIK-012 | P2 | Confirmed | M–L | `getQuizStats`/history tanpa limit |
| HIK-013 | P2 | Confirmed | S | Splash 4 detik tetap |
| HIK-014 | P2 | Confirmed | S–M | Google/Apple login mati + deps |
| HIK-015 | P2 | Confirmed | S–M | Audio kana selalu TTS |
| HIK-016 | P2 | Unverified | M | Rules Firestore/Storage tidak ada di repo |
| HIK-017 | P2 | Confirmed | S | Firebase init tanpa try/catch |
| HIK-018 | P3 | Confirmed | M | String hardcoded |
| HIK-019 | P3 | Confirmed | S | Helper tes notifikasi di produksi |
| HIK-020 | P3 | Confirmed | S–M | Kebersihan repo & CI |
| HIK-021 | P3 | Confirmed | M–L | Aksesibilitas |
| HIK-022 | P2 | Confirmed | S | Reset sandi keyboard + gradien |
| HIK-023 | P2 | Confirmed | M | Validasi email lemah, tanpa verifikasi |
| HIK-024 | P2 | Confirmed | S–M | Gradien no-op + light theme tanpa textTheme |
| HIK-025 | P3 | Likely | S | Formula level XP beda |
| HIK-026 | P0 | Likely | S | Android release tanpa INTERNET |
| HIK-027 | P1 | Confirmed | S | Leaderboard field mismatch |
| HIK-028 | P1 | Confirmed | M | Leaderboard bocorkan dokumen user |
| HIK-029 | P2 | Confirmed | S | Unlock level tidak refresh UI |
| HIK-030 | P3 | Confirmed | S | Label +10 XP vs +5 XP |
| HIK-031 | P2 | Confirmed | S–M | Review fake success + i18n + mounted |
| HIK-032 | P2 | Confirmed | S | Kamus TTS ketiga + tooltip hardcode |
| HIK-033 | P1 | Confirmed | S | iOS tanpa izin kamera/galeri |
| HIK-034 | P2 | Confirmed | M | Learned otomatis saat tap kartu |
| HIK-035 | P1 | Confirmed | M–L | Hapus akun tidak tuntas |
| HIK-036 | P3 | Confirmed | S | High score skor mentah vs persen |
| HIK-037 | P2 | Confirmed | S–M | Latihan menulis: repaint/grid/validasi |
| HIK-038 | P2 | Confirmed | S | Panduan aksara: dark mode & auto-selesai |
| HIK-039 | P3 | Confirmed | S | Layar Tentang: future di build, 38×38 |
| HIK-040 | P3 | Confirmed | S | Nama aplikasi tidak konsisten |
| HIK-041 | P3 | Confirmed | M | Notifikasi: timezone, exact alarm, cancelAll |
| HIK-042 | P3 | Confirmed | S (hapus) / M (implementasi) | SRS write-only |
| HIK-043 | P3 | Confirmed | S | AuthProvider subscription leak |
| HIK-044 | P3 | Confirmed | M | 61 deprecated Material API |
| HIK-045 | P3 | Confirmed | M | Tanpa crash reporting/analytics |

## E. Distribusi Akhir

| Severity | Jumlah | ID |
|---|---:|---|
| P0 | 1 | HIK-026 |
| P1 | 6 | HIK-001, HIK-002, HIK-027, HIK-028, HIK-033, HIK-035 |
| P2 | 24 | HIK-003, HIK-004, HIK-005, HIK-006, HIK-007, HIK-008, HIK-009, HIK-010, HIK-011, HIK-012, HIK-013, HIK-014, HIK-015, HIK-016, HIK-017, HIK-022, HIK-023, HIK-024, HIK-029, HIK-031, HIK-032, HIK-034, HIK-037, HIK-038 |
| P3 | 14 | HIK-018, HIK-019, HIK-020, HIK-021, HIK-025, HIK-030, HIK-036, HIK-039, HIK-040, HIK-041, HIK-042, HIK-043, HIK-044, HIK-045 |
| **Total** | **45** | |

Confidence: **Confirmed 42** · **Likely 2** (HIK-025, HIK-026) · **Unverified 1** (HIK-016).

> Catatan: HIK-026 (absennya izin `INTERNET` di manifest `main`) terkonfirmasi dari source;
> dampak runtime pada build release berstatus Likely karena merged manifest release belum dibangun.
> Registry ini (45 temuan) adalah sumber kebenaran nomor ID untuk seluruh dokumen audit.
