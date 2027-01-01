# 09 — Kualitas Pengujian & Verifikasi

## 1. Ringkasan Eksekusi

| Pemeriksaan | Perintah | Hasil | Artefak |
|---|---|---|---|
| Static analysis | `flutter analyze` | **89 issues: 0 error, 2 warning, 87 info** | `C:\Users\MSI 1650\AppData\Local\Temp\opencode\hikata_analyze.txt` (di luar repo) |
| Automated tests | `flutter test --reporter compact` | **5 lulus, 0 gagal** | `C:\Users\MSI 1650\AppData\Local\Temp\opencode\hikata_test.txt` |
| Screenshot harness | (bagian dari test di atas) | 11 PNG di `test/_screenshots/01..11.png` (lebar 780 px) | `test/_screenshots/` |
| Toolchain | — | Flutter 3.50.4, Dart 3.14.4 | output analyze/test |

**Semua file tes & screenshot berstatus untracked** (belum masuk commit baseline
`9408c3d`), dan direktori `test/` tidak ada di commit. Tidak ada folder `.github/`/CI,
tidak ada konfigurasi coverage, tidak ada `integration_test/`.

## 2. Rincian `flutter analyze` (89 issues)

- **Error: 0** — tidak ada kode yang gagal dikompilasi.
- **Warning: 2**, keduanya di `test/_probeC_test.dart:2,6` (`unused_import`) — file probe tes,
  bukan kode aplikasi.
- **Info: 87**
  - **61 di `lib/`**: seluruhnya deprecation `package:flutter/material.dart` →
    `material_ui` (Flutter 3.50.4) — dicatat sebagai **HIK-044** (P3).
  - **28 di `test/`**: 26 info + 2 warning, termasuk file probe tes — bukan prioritas produk
    tetapi menandakan tes eksperimental belum dirapikan.
- `analysis_options.yaml` hanya mengaktifkan `flutter_lints` dan mengecualikan `lib/gen/**`;
  tidak ada aturan tambahan untuk disiplin kode/performa (mis. `prefer_const_constructors`,
  `use_build_context_synchronously`). Beberapa temuan (HIK-031 `context.t` sebelum
  `await`, `setState` setelah `await`) lolos analyzer karena linter belum menandai atau
  pola tidak tertangkap.

## 3. Rincian Tes yang Ada (5)

Terdaftar dari `test/` (semua untracked):

| File | Test | Isi |
|---|---|---|
| `_probe2_test.dart:5` | `minimal` | probe sederhana |
| `_probeA_test.dart:17` | `A fonts only` | probe font Jepang |
| `_probeC_test.dart:10` | `C capture` | probe capture (memiliki unused import) |
| `_probe_test.dart:22` | `probe jp fonts` | probe font Jepang |
| `screenshot_test.dart:384` | `Stage 1 real-app screenshots` | merender 11 layar memakai `fake_firebase.dart`, menghasilkan PNG |

Karakter tes:
- Empat file pertama adalah **probe eksperimen** (font/kanvas/capture), bukan tes perilaku.
- `screenshot_test.dart` adalah harness visual yang memakai **fake Firebase**
  (`test/_screenshot_support/fake_firebase.dart`) dan menghasilkan screenshot; tidak ada
  bukti baseline golden yang dibandingkan (output berupa file PNG, bukan `matchesGoldenFile`).
- **Tidak ada satu pun** unit test untuk service, provider, data, formula XP/level, streak,
  atau validasi; tidak ada widget test interaksi; tidak ada integration test Firebase.
- Nama tes tidak memuat ID fitur dan cakupan tidak terukur (`flutter test --coverage` belum
  pernah dijalankan).

## 4. Celah Pengujian per Domain (dipetakan ke Temuan)

| Domain | Yang belum diuji | Temuan terkait |
|---|---|---|
| Auth & sesi | register → navigasi langsung; reset password generik; validasi email; verifikasi email; error mapping | HIK-005, 006, 023, 043 |
| Hapus akun | re-auth, hapus subkoleksi, kegagalan `delete()` | HIK-035 |
| Profil & provider | `clear()` mereset semua state; `updateName` mengembalikan false saat gagal; baca user tunggal | HIK-003, 008, 011 |
| Misi & XP | tanggal lokal & query `created_at_str`; misi streak hanya saat aktif; klaim paralel atomik; `addXp` formula level | HIK-001, 009, 010, 025, 030, 036 |
| Kuis & progress | opsi <4; unlock level refresh UI; SRS; statistik tanpa limit; learned saat tap | HIK-007, 011, 012, 029, 034, 042 |
| Firebase client | error ditelan → UI sukses palsu; timeout/offline; rules ditolak | HIK-003, 016 |
| Startup & platform | init gagal; splash durasi; manifest release berisi INTERNET; Info.plist iOS | HIK-013, 017, 026, 033 |
| UI/UX | golden light+dark; lebar 320/360/390/430; keyboard reset sandi; tap target; teks i18n; fake success ulasan | HIK-018, 021, 022, 024, 031, 032, 037, 038, 039, 040 |
| Audio/notifikasi | TTS tunggal & fallback file; perubahan timezone; `cancelAll`; reschedule resume | HIK-015, 032, 041 |
| Observability | error handler global, crash reporting | HIK-017, 045 |
| Hygiene | tes non-probe untuk kode inti; CI; dependensi tak terpakai; SQLite mati | HIK-004, 014, 019, 020, 044 |

**Tidak ada temuan yang sudah dilindungi regression test**: semua 45 ID belum memiliki test
otomatis yang akan gagal bila bug muncul kembali.

## 5. Verifikasi Statis yang Dilakukan Saat Audit

Ini bukan pengganti test otomatis, tetapi bukti yang sudah dicek silang:

- **Data belajar:** Hiragana 16 grup / 92 karakter; Katakana 16 grup / 92 karakter;
  `ScriptGuideData.items` **8 item** (bukan 9); kosakata 49 entri; aset audio hanya
  `wrong.wav`, `win.wav`, `correct.wav`.
- **Dependency & aset:** font Poppins 3 varian; `Henny_Penny` ada di aset tetapi tidak
  dipakai; dependency tak terpakai teridentifikasi (HIK-014); `database_helper.dart` tidak
  diimpor di `lib/` (HIK-004).
- **Android manifest:** `src/main` tanpa `INTERNET`; `src/debug` dan `src/profile` dengan
  `INTERNET`; plugin Firebase inti yang diperiksa tidak menambah `INTERNET`; merged manifest
  debug memuat `INTERNET`; **merged manifest release belum dibuat/diperiksa** → HIK-026
  berstatus Likely.
- **iOS:** `ios/Runner/Info.plist` tidak memuat `NSCameraUsageDescription` /
  `NSPhotoLibraryUsageDescription`; tidak ada entitlement Apple Sign-In.
- **Konfigurasi:** `android/key.properties` (85 B) dan `android/app/release-key.jks` (2730 B)
  ada di working tree lokal, gitignored; `android/app/google-services.json` ter-track;
  tidak ada `firestore.rules`/`storage.rules`/`.firebaserc` (HIK-016).
- **Screenshot:** 11 PNG diperiksa manual (mode terang, data palsu); temuan visual dicatat
  di `07-FRONTEND-UIUX.md`.
- **Git status:** hanya file di `docs/audit/` yang ditambahkan audit ini; perubahan user
  yang sudah ada sebelumnya (file Android build/gradle, `AGENTS.md`, `test/`) tidak disentuh.

## 6. Yang Tidak Dapat Diverifikasi di Audit Read-Only

- Runtime nyata di perangkat Android/iOS (terutama iOS untuk izin kamera & Apple Sign-In).
- Build release APK/AAB dan isi merged manifest release (HIK-026).
- Aturan Firestore/Storage produksi dan perilaku query terhadap rules (HIK-016).
- Ukuran dokumen `users/{uid}` produksi & dampak batas 1 MiB (HIK-002).
- Perilaku TTS/engine audio di perangkat nyata (HIK-015, HIK-032).
- Exact alarm & notifikasi pada OEM perangkat (HIK-041).
- Waktu nyata startup/splash dan latensi Firestore (butuh profiling, `08-PERFORMANCE.md`).

## 7. Rencana Pengujian yang Disarankan

### 7.1 Unit test (prioritas tinggi, fake/mock)
- `AuthProvider`/`FirebaseAuthService`: register sukses memicu sesi, reset selalu generik,
  mapping error, validasi email (`masuk.dart`).
- `ProfileProvider`: `clear()` mengosongkan semua field (termasuk `photoUrl`,
  `unlockedAchievements`); `updateName` false saat service gagal.
- `MissionProvider`: misi lesson dengan tanggal hari ini/kemarin; misi streak butuh aktivitas
  hari ini; klaim paralel hanya menambah XP sekali.
- `XpRules` (baru): tabel XP→level, reward konsisten (+5 karakter baru, +20 panduan aksara).
- `data_kuis`: jumlah opsi selalu 4 untuk pool 0..N, tidak ada duplikat, `correctIndex` benar.
- `layanan_progres.dart`: `getProgress` tidak melakukan write; fungsi murni streak; batas
  `handleQuizSubmission` (lulus ≥80%).
- `layanan_audio`: pemilihan file vs TTS; `layanan_notifikasi`: timezone/`cancelAll`.
- `user_model_firebase`: serialisasi/deserialisasi Timestamp.

### 7.2 Widget/integration test
- Register → langsung `TataUtama` (tanpa LoginScreen).
- Kuis → hasil → unlock tab level berikutnya tanpa keluar layar.
- Tap kartu karakter → bottom sheet → tandai selesai eksplisit (bukan otomatis).
- Reset sandi dengan keyboard terbuka (`tester.binding.window.viewInsets`) → field tetap
  terlihat & bisa di-submit.
- Ulasan: `launchUrl` gagal → tidak menunjukkan sukses palsu.
- Panduan aksara: buka-tutup sheet tanpa konfirmasi tidak menandai selesai.
- Hapus akun: sesi lama → alur re-auth; hapus subkoleksi; error ditampilkan.
- Papan peringkat: highlight user aktif, nama tampil, payload tanpa email/photo.

### 7.3 Golden & responsive
- Golden test light+dark untuk 11 layar utama; tambah layar auth, reset sandi, latihan
  menulis, pengalaman, tentang, splash.
- Matriks lebar 320/360/390/430 dengan teks scale 1.0/1.3/1.5; gagal bila overflow.
- Pemeriksaan otomatis: semua `TextStyle.fontSize >= 13`; target sentuh ≥44×44
  (`Semantics`/hit test).

### 7.4 Firebase Emulator & rules
- `firebase emulators:exec` menjalankan integration test Auth/Firestore/Storage.
- Rules test: akses lintas user ditolak, `list users` ditolak, field terlarang ditolak,
  leaderboard hanya field publik, hapus akun recursive.
- Seed data besar (500 riwayat) untuk verifikasi batas query/pagination & performa.

### 7.5 CI (usulan workflow)
```yaml
# .github/workflows/ci.yml (usulan, belum dibuat)
- flutter pub get
- flutter analyze --fatal-infos         # setelah HIK-044 dibereskan
- flutter test --coverage
- flutter test --dart-define=... (golden)
- flutter build apk --debug             # dan build appbundle --release di runner ber-secret
- firebase emulators:exec --only firestore,auth 'flutter test test/integration'
```
Gate PR: analyze bersih, semua test lulus, coverage tidak turun (target awal mis. 40% lalu
naik), golden tidak berubah tanpa persetujuan.

## 8. Kesimpulan Kualitas Pengujian

- **Positif:** analyzer tanpa error; ada 5 tes yang lulus; harness screenshot berhasil
  merender 11 layar dengan fake Firebase sehingga audit UI bisa faktual.
- **Risiko utama:** tes yang ada hampir seluruhnya probe/harness, **bukan pengaman regresi**;
  tidak ada CI; folder `test/` untracked; nol cakupan logika bisnis/int, auth, keamanan, atau
  platform. Semua 45 temuan lahir dari kode & konfigurasi, bukan dari test yang gagal.
- **Urutan perbaikan QA:** (1) commit & rapikan `test/` + hapus probe; (2) unit test inti
  (`XpRules`, misi, kuis, profil) bersamaan W1–W2; (3) widget/golden test UI; (4) Firebase
  Emulator + rules test saat HIK-016; (5) CI wajib sebelum rilis.
