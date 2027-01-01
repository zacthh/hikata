# 10 — Tech Debt & Kesehatan Repo

Dokumen ini menginventarisasi utang teknis yang tidak selalu berupa bug pengguna: kode mati,
duplikasi, dependency tak terpakai, ketidakkonsistenan model, praktik pipeline, dan artefak
repo. Semua item memetakan ke ID di `03-FINDINGS-REGISTRY.md`; tidak ada ID baru.

## 1. Peta Utang Teknis

| Kategori | ID | Inti utang | Effort | Bunga (biaya dibiarkan) |
|---|---|---|---|---|
| Error handling | HIK-003 | Semua method `FirebaseDataService` menangkap exception → `debugPrint`/default | M–L | Bug & kegagalan rules tersembunyi, debugging buta |
| Kode mati storage | HIK-004 | `database_helper.dart` (SQLite v5) tidak diimpor; SHA-256 tanpa salt; formula level kedua | S | Dependency & kebingungan skema; risiko dipakai ulang |
| Dependency mati | HIK-014 | Google/Apple sign-in tidak diekspos; `firebase_storage`, `google_fonts`, `tutorial_coach_mark`, `sqflite`, `crypto`, `path` tak terpakai | S–M | APK lebih besar, supply-chain surface, update dependency sia-sia |
| Formula ganda | HIK-025 | Ambang level hidup (100/200/300) vs dead code (100/250/500/1000) | S | Salah dokumen/migrasi |
| Kode tes di lib | HIK-019 | Helper tes notifikasi (`layanan_notifikasi.dart:195-243`) di kode produksi | S | Kode diverifikasi di rilis, membingungkan |
| Repo hygiene & CI | HIK-020 | Artefak root ter-track (`audit_strings.txt` 908 KB, `design_mockups.html`, laporan build gradle, `original_progres.dart`, `test_tutorial.dart`), README template, `test/` untracked, tanpa `.github/` | S–M | Onboarding lambat, kolaborasi rawan, tidak ada gate kualitas |
| Tema ganda | HIK-024 | `HiKataColors` (ThemeExtension) vs `AppColors`; light tanpa `textTheme`; gradient no-op | S–M | Dark mode rusak, UI inkonsisten |
| String hardcoded | HIK-018 | Literal Indonesia tersisa meski slang/i18n sudah ada | M | i18n bolong, copy reward rawan salah (HIK-030/038) |
| Arsitektur Firebase | HIK-016 | Rules/index tidak ada di repo; `firebase.json` hanya blok flutter | M | Keamanan/data tidak dapat di-review/deploy terkontrol |
| Model data liar | HIK-027, HIK-028 | Field gamifikasi raw map; campur camelCase/snake_case; field mati `totalScore`/`unlockedLevel`; `nama` vs `name` | S–M | Bug kontrak berulang, PII bocor |
| TTS berlapis | HIK-032 | 3 instance `FlutterTts` (`layanan_audio`, `layanan_pelafalan`, `layar_kamus`) | S | Resource leak, perilaku audio beda |
| Stream tanpa dispose | HIK-043 | `authStateChanges.listen` di `AuthProvider` tidak disimpan/dicancel | S | Listener bocor |
| Toolchain tertinggal | HIK-044 | 61 import `material.dart` deprecated di `lib/`; total 87 info + 2 warning test | M | Analyzer noise menyamarkan masalah baru; upgrade Flutter menyakitkan |
| Observability | HIK-045 | Tanpa crash reporting/analytics/performance; error hanya `debugPrint` | M | Insiden produksi tidak terdeteksi |
| Platform/deploy | HIK-026, HIK-033 | Manifest/izin iOS belum bersih; signing tidak terdokumentasi | S | Rilis gagal/crash |
| Utilitas performa | HIK-011, HIK-012, HIK-042 | Query tanpa limit, write saat read, tulis SRS write-only | M | Biaya Firestore & latensi naik terus |
| UX debt | HIK-013, HIK-022, HIK-031, HIK-037, HIK-038 | Delay buatan, keyboard menutup form, fake success, kanvas repaint, copy reward | S–M | Kepercayaan pengguna turun |

## 2. Duplikasi & Kode Mati

### 2.1 Layer SQLite mati — HIK-004 (P2)
- `lib/database/database_helper.dart`: DB v5, tabel `users`, `progress`, `quiz_history`,
  `study_streak`, `learned_characters`, `claimed_missions`, `srs_stats`; tidak diimpor file
  lain di `lib/`. Hash password `sha256.convert(bytes)` tanpa salt (`:18`); formula level
  100/250/500/1000 (`:310-315`) bentrok dengan `firebase_data_service.dart:96-122`
  (HIK-025).
- Dependency `sqflite`, `crypto`, `path` hanya hidup karena file ini. **Hapus file + tiga
  dependency setelah grep memastikan tidak ada import tersembunyi** (tes/alat) → selesai
  HIK-004 dan sebagian HIK-014.

### 2.2 Field & model mati di Firestore
- `totalScore` dan `unlockedLevel` di `UserModelFirebase` (`user_model_firebase.dart:24-27`)
  hanya diisi 0/1 saat pembuatan; tidak ada pembaca di `lib/` (diverifikasi grep). Sumber
  nyata: `xp`/`level` + `hiragana_level`/`katakana_level`. Bersihkan setelah migrasi data
  (`06-DATABASE-API.md`).
- Model hanya mencakup subset dokumen; field gamifikasi ditulis sebagai map literal → typo
  `nama` lolos compiler (HIK-027). Rekomendasi: model/skema bersama atau konstanta key.
- Penamaan campur: `createdAt`, `lastActive`, `photoUrl` (camel) vs `updated_at`,
  `hiragana_percent`, `last_study_date`, `script_guide_level` (snake).

### 2.3 Tiga engine TTS — HIK-032 (P2, bagian)
`layanan_audio.dart:12`, `layanan_pelafalan.dart`, `layar_kamus.dart:16`. Rate/language
diset berbeda (0.5 vs 0.38) dan `dispose` tidak seragam. Satukan ke satu service.

### 2.4 Helper tes bocor ke `lib/` — HIK-019 (P3)
`layanan_notifikasi.dart:195-243` berisi helper tes notifikasi. Pindahkan ke
`test/`/`tool/` atau bungkus kondisi debug; pastikan tidak dipanggil di produksi.

### 2.5 Aset & skrip
- Font `Henny_Penny` ada di aset tetapi tidak dipakai; Poppins dipakai.
- `assets/audio/` hanya tiga SFX (`wrong.wav`, `win.wav`, `correct.wav`), sedangkan niat
  audio kana belum terpenuhi (HIK-015).
- `tool/gen_notif_icon.dart` (skrip generator ikon notifikasi) sah sebagai tooling, bukan
  utang.
- `lib/gen/strings.g.dart` (~145 KB generated) di-exclude analyzer; tidak di masalah, tetapi
  setiap perubahan `slang.yaml` butuh regenerate (belum terdokumentasi).

## 3. Dependencies & Toolchain

- **Dependency bermasalah** (`pubspec.yaml`): fitur Google/Apple login ada di kode tetapi
  tidak ada tombol UI (HIK-014) → `google_sign_in 6.2.1` + `sign_in_with_apple 8.1.0`
  membawa kode platform (entitlement/URL scheme) tanpa manfaat; `firebase_storage` tidak
  dipakai (padahal solusi HIK-002 justru membutuhkannya atau dihapus); `google_fonts`,
  `tutorial_coach_mark`, `sqflite`, `crypto`, `path` tidak terpakai.
- **Dev dependencies:** `flutter_lints 6`, `build_runner 2.4.9`, `json_serializable 6.14` ok;
  `image 4.8` & `flutter_launcher_icons` untuk tooling ikon.
- **Deprecation:** 61 import `material.dart` di `lib/` (Flutter 3.50.4 → `material_ui`) —
  HIK-044. Perlu migrasi mekanis + `flutter analyze` bersih; pertimbangkan CI `--fatal-infos`
  setelahnya.
- **SDK constraint:** `sdk: ^3.11.5`; Flutter 3.50.4/Dart 3.14.4 di mesin audit. Lock file
  ada? (tidak dicek ulang di sini; pembaca perlu menjalankan `flutter pub outdated`).

## 4. Arsitektur & Pola

- **State management:** provider kustom (`ChangeNotifier`/InheritedNotifier) tanpa package;
  `authProv`, `profileProv`, `missionProv` di `main.dart`/`tata_utama.dart`. Sederhana dan
  cukup untuk skala app, tetapi:
  - Profile/Mission memanggil service langsung dan saling memicu beban baca ganda
    (HIK-011/012).
  - Tidak ada abstraksi interface service → sulit di-unit-test tanpa fake Firebase (HIK-020/
    `09-TESTING.md`).
  - Subscription auth tidak di-dispose (HIK-043).
- **Error handling:** pola `try { ... } catch (e) { debugPrint(...); return default; }` di
  seluruh `FirebaseDataService` (HIK-003). Tidak ada tipe `Result`, exception domain, atau
  mapping error UI. Ini akar dari banyak "sukses palsu" (ulasan, kuis, klaim, simpan nama).
- **Validasi domain terpusat:** tidak ada. Aturan XP tersebar di `layanan_progres.dart`
  (+5 per karakter baru), `provider_profil.dart` (+20 saat panduan aksara selesai),
  `provider_misi.dart` (reward misi), dan label UI (`+10 XP`). Butuh
  `XpRules`/`RewardPolicy` (HIK-025/030/038).
- **Tanggal & waktu:** campur `DateTime.now()`, ISO string, `yyyy-MM-dd`, Timestamp server,
  dan timezone hardcode `Asia/Jakarta` (HIK-001, HIK-041). Butuh util tanggal tunggal
  (zona perangkat) + test.
- **i18n:** slang sudah dipakai (`context.t.*`) mayoritas layar; sisa hardcode (HIK-018)
  dan `review_tag` menyimpan teks terjemahan (HIK-031) menunjukkan belum ada aturan "simpan
  key, tampilkan terjemahan".
- **Tema:** dua sistem warna (HIK-024); tidak ada test golden; beberapa layar hardcode
  `AppColors`/`Colors.white`. Butuh satu sumber token dan sweeper hardcode.
- **Routing:** `Navigator.push` manual di banyak tempat; tidak ada router bernama. Untuk
  skala saat ini memadai; tidak dijadikan temuan.

## 5. Repo, Konfigurasi & Kolaborasi

### 5.1 Hygiene repo — HIK-020 (P3)
- Root ter-track berisi artefak audit/kerja: `audit_strings.txt` (908 KB),
  `audit_strings2.txt`, `audit_widgets_text.txt`, `audit_text_single.txt`,
  `audit_ui_strings.txt`, `original_progres.dart`, `test_tutorial.dart`,
  `design_mockups.html` (58 KB); `android/build/reports/problems/problems-report.html` juga
  ter-track. `prompt.md` adalah brief desain, bukan bagian aplikasi.
- `README.md` (645 B) masih template Flutter (`# hikata`).
- `test/` seluruhnya untracked; 11 screenshot & fake Firebase belum masuk repo.
- Tidak ada `.github/` (CI/PR template/issue), tidak ada `CONTRIBUTING.md`, tidak ada
  instruksi setup Firebase/rules/slang/build_runner.
- File Android yang dimodifikasi user sebelum audit (`android/app/build.gradle.kts`,
  `android/gradle.properties`, `android/settings.gradle.kts`,
  `android/gradle/wrapper/gradle-wrapper.properties`,
  `android/build/reports/problems/problems-report.html`) adalah pekerjaan lokal yang tidak
  disentuh audit; perlu diputuskan sebelum commit.
- `android/key.properties` dan `android/app/release-key.jks` ada lokal & gitignored;
  `google-services.json` ter-track (normal untuk konfigurasi klien, tetapi pastikan API key
  restriction di Cloud Console). Tidak ada `.firebaserc`; `firebase.json` hanya `flutter`.

### 5.2 Paket & penamaan
- Package Dart `ppkd_b6` (bukan `hikata`); nama tampilan Android "HI Kata", iOS "Hikata",
  README "hikata" (HIK-040). Rename package berdampak luas; minimal samakan nama tampilan
  dulu, rename belakangan dengan rencana.
- Versi `1.0.0+6` di `pubspec.yaml`.

## 6. Observability & Operasional

- Tidak ada Crashlytics/Sentry/analytics/performance monitor (HIK-045); error hanya
  `debugPrint` (hilang di release) dan ditelan (`HIK-003`). Tidak ada global error handler
  (`FlutterError.onError`, `PlatformDispatcher.onError`), `Firebase.initializeApp` tanpa
  try/catch (HIK-017).
- Tidak ada logging terstruktur/crash-safe, tidak ada feature flag/remote config.
- Tidak ada rules/index Firebase di repo (HIK-016), tidak ada App Check.
- Build release: signing lokal tersedia, tetapi bergantung pada file di mesin developer
  (`android/key.properties`, `android/app/release-key.jks`); CI belum ada.

## 7. Skor Kesehatan Teknis (Kualitatif)

| Dimensi | Skor (1–10) | Alasan |
|---|---|---|
| Kejelasan arsitektur | 5 | Layering layar/provider/service jelas, tetapi tanggung jawab data tersebar |
| Konsistensi model data | 3 | Raw map, field mati, camel/snake campur, typo lolos compiler |
| Error handling | 2 | Semua error ditelan; fake success |
| Testing & QA | 2 | 5 tes probe/harness; tanpa CI; nol unit test perilaku |
| Dependency hygiene | 4 | Banyak dependency tak dipakai; fitur mati |
| Keamanan & konfigurasi | 4 | Tanpa rules di repo; PII di leaderboard/base64 |
| UI/i18n/tema | 5 | i18n sebagian besar ada, tetapi hardcode & dual theme |
| Observability | 2 | Tanpa crash reporting/analytics |
| Repo/docs | 3 | README template, artefak ter-track, test untracked |
| Performa | 4 | Overfetch, write saat read, splash 4 dtk |
| **Rata-rata kasar** | **±3,4** | Perlu perbaikan sistematis, bukan rewrite |

## 8. Urutan Pembayaran Utang (Pragmatis)

1. **Bersih-bersih aman (S):** hapus `database_helper.dart` + dependency mati (HIK-004/014
   sebagian), pindahkan helper tes notifikasi (HIK-019), hapus field model mati setelah
   migrasi (HIK-027), hapus aset Henny_Penny jika yakin.
2. **Fundasi kepercayaan:** `Result`/error propagation (HIK-003) + crash reporting
   (HIK-045) + handler global (HIK-017).
3. **Satu sumber aturan:** `XpRules` + util tanggal + generator kuis → bereskan HIK-025,
   HIK-030, HIK-038, HIK-036, HIK-001, HIK-007, HIK-009.
4. **Data & biaya:** agregat stats + hilangkan write-saat-read (HIK-011/012), klaim atomik
   (HIK-010), hapus/batch SRS (HIK-042), foto ke Storage (HIK-002), leaderboard proyeksi
   (HIK-027/028).
5. **Pipeline:** commit `test/`, CI analyze/test/build, README & rules (HIK-016/020),
   migrasi `material_ui` (HIK-044).
6. **UI/i18n/tema:** satu sistem token (HIK-024), sweep hardcode (HIK-018), sweep ukuran
   font/tap target (HIK-021).

## 9. Hal yang Sengaja Tidak Diubah

Audit ini **tidak mengubah kode aplikasi, konfigurasi, dependency, database, atau file tes**.
Semua rekomendasi di atas bersifat usulan untuk dikerjakan pada fase remediasi
(`12-REMEDIATION-ROADMAP.md`). Perubahan user yang sudah ada di working tree (file Android
build/gradle, `AGENTS.md`, `test/` untracked) dibiarkan apa adanya.
