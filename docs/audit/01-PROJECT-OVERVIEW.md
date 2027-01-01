# 01 — Project Overview

## Identitas Aplikasi
| Item | Nilai | Sumber |
|---|---|---|
| Nama package/pubspec | `ppkd_b6` | `pubspec.yaml:1` |
| Nama produk di UI | "HI Kata" (Hikata) | `layar_splash.dart:128`, `README` judul `hikata` |
| Versi | `1.0.0+6` | `pubspec.yaml:19` |
| Deskripsi pubspec | "A new Flutter project." | `pubspec.yaml:2` |
| SDK constraint | `^3.11.5` | `pubspec.yaml:22` |
| Flutter terpasang | 3.50.4 stable / Dart 3.14.4 | `flutter --version` |
| Platform tersedia di repo | android, ios, web, windows, macos, linux | struktur folder |
| Firebase project | `hi-kata` (appId Android `1:1053196244520:android:76229f24c2398cbab1871d`) | `firebase.json` |

## Tujuan Produk (disimpulkan dari kode & teks)
Aplikasi belajar aksara Jepang untuk penutur Indonesia & Inggris:
- Belajar **Hiragana** dan **Katakana** (dasar, dakuten/handakuten, youon) dengan kartu, audio pelafalan, dan panduan menulis.
- **Kuis** per level (hiragana/katakana/mixed) termasuk mode listening, plus "Latihan Cepat" dari huruf yang sudah dipelajari, dan kuis kosakata.
- **Kamus** kosakata Jepang sederhana (statis, ±41 entri).
- **Gamifikasi**: XP, level, streak harian, misi harian (3 misi), badge pencapaian, papan peringkat.
- **Progres** tersimpan di cloud per user (Firebase Firestore) + profil (avatar, foto, ganti nama, hapus akun).
- **Tema** terang/gelap, **bahasa** Indonesia/Inggris (slang), **notifikasi** pengingat harian & inaktivitas.
- **Pemandu (tutorial)** `tutorial_coach_mark` — ada layar walkthrough/onboarding.

## Teknologi & Dependensi (pubspec.yaml)
Dependensi runtime utama:
- UI/State: `flutter`, `provider ^6.1.5+1`, `cupertino_icons`, `google_fonts ^6.3.0` (perlu dicek apakah dipakai), `confetti ^0.8.0`, `tutorial_coach_mark ^1.3.3`
- Firebase: `firebase_core ^4.11.0`, `firebase_auth ^6.5.4`, `cloud_firestore ^6.6.0`, `firebase_storage ^13.4.3` (tidak ditemukan pemakaian), `google_sign_in 6.2.1` (dipakai di service, tidak ada tombol UI), `sign_in_with_apple ^8.1.0` (sama)
- Lokal: `shared_preferences ^2.5.5`, `sqflite ^2.4.2+1` (dead code), `path ^1.9.1` (untuk database_helper), `crypto ^3.0.7` (dead code), `json_annotation ^4.12.0`
- Media: `audioplayers ^6.7.1`, `flutter_tts ^4.2.5`
- Notifikasi: `flutter_local_notifications ^22.0.1`, `timezone ^0.11.1`
- Lain: `slang ^3.32.0`, `slang_flutter`, `flutter_localizations`, `url_launcher ^6.3.2`, `package_info_plus ^10.2.0`, `image_picker ^1.2.3`

Dev dependencies: `flutter_lints ^6.0.0`, `flutter_test`, `flutter_launcher_icons ^0.14.4`, `build_runner ^2.4.9`, `image ^4.8.0`, `json_serializable ^6.14.0`.

## Entry Point & Alur Awal (dari `lib/main.dart`)
1. `WidgetsFlutterBinding.ensureInitialized()`
2. `NotificationService.init()` (timezone, channel, inisialisasi plugin; iOS minta izin notif saat init)
3. `PronunciationService.init()` (TTS ja-JP)
4. `ThemeService.init()` (baca `app_theme_mode` dari SharedPreferences)
5. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` — **tanpa try/catch**
6. Baca `selected_language` dari SharedPreferences (default `'id'`), set locale slang.
7. `NotificationService.scheduleInactivityReminder()` dijalankan tiap app dibuka + saat `AppLifecycleState.resumed`.
8. `MultiProvider`: `AuthProvider`, `ProfileProvider()..loadProfileData()`, `MissionProvider()..loadMissions()` + `TranslationProvider`.
9. `MaterialApp` dengan `home: SplashScreen()`, tema `AppThemes.light/dark`, `themeMode` dari `ThemeService.themeModeNotifier`.

## Alur Splash → Layar Berikut (`layar_splash.dart`)
Timer 4 detik → baca prefs:
- `FirebaseAuth.instance.currentUser != null` → `TataUtama` (4 tab: Beranda, Kamus, Progres, Profil)
- else `has_completed_onboarding` → `LoginScreen`
- else `has_seen_walkthrough` → `HomeReasonScreen` (`alasan_beranda.dart`)
- else `language_selected` → `OnboardingScreen`
- else `LanguageSelectScreen`

## Peta Layar (`lib/layar`)
- Auth: `masuk.dart` (Login), `daftar.dart` (Register), `reset_sandi.dart` (Lupa sandi)
- Pengenalan: `pilih_bahasa.dart`, `layar_onboarding.dart`, `layar_selamat_datang.dart`, `alasan_beranda.dart`, `tujuanbelajar.dart`
- Utama (`tata_utama.dart` IndexedStack): `pembelajaran/dasbor_belajar.dart`, `kamus/layar_kamus.dart`, `layar_progres.dart`, `layar_profil.dart`
- Belajar: `pembelajaran/layar_hiragana.dart`, `layar_katakana.dart`, `layar_panduan_aksara.dart`, `layar_tabel_pengenalan.dart`, `layar_latihan_menulis.dart`
- Kuis: `kuis/layar_kuis.dart`, `kuis/layar_kuis_kosakata.dart`, `kuis/layar_hasil_kuis.dart`
- Lain: `layar_papan_peringkat.dart`, `layar_pengalaman.dart`, `tentang/layar_tentang_aplikasi.dart`, `layar_syarat_ketentuan.dart`

## Model Data (Firestore, aktif)
Koleksi `users/{uid}` (dokumen user) — field dari kode:
- Profil: `uid`, `name`, `email`, `photoUrl` (data URL base64), `avatar` (emoji, default 🐼), `createdAt`, `lastActive`, `totalScore`, `unlockedLevel`
- Progres: `xp`, `level`, `hiragana_percent`, `katakana_percent`, `hiragana_level`, `katakana_level`, `script_guide_level`, `updated_at`
- Streak: `last_study_date` (string `yyyy-MM-dd`), `current_streak`, `best_streak`

Subkoleksi per user:
- `quiz_history/{autoId}`: `quiz_type`, `score`, `total`, `created_at` (Timestamp)
- `learned_characters/{character}`: `character`, `created_at`, `created_at_str` (ISO string)
- `claimed_missions/{date}_{missionType}`: `date`, `mission_type`, `xp_reward`, `created_at`
- `srs_stats/{character}`: `character`, `correct_count`, `wrong_count`, `last_reviewed`
- `achievements/{achievementId}`: `id`, `unlocked_at`

Badge achievement: `badge_pemula` (0 XP), `badge_pelajar` (100), `badge_terampil` (300), `badge_ahli` (800), `badge_master` (2000).

## Model Data (SQLite, TIDAK DIPAKAI)
`lib/database/database_helper.dart` — DB `hikata_database.db` versi 5, tabel `users`, `progress`, `quiz_history`, `study_streak`, `learned_characters`, `claimed_missions`, `srs_stats`. Tidak ada file lain yang mengimpor/referensi (diverifikasi via grep).

## Fitur & Status
| Fitur | Status dari kode |
|---|---|
| Belajar Hiragana/Katakana per level | Ada (level terkunci berurutan) |
| Panduan aksara (langkah) | Ada |
| Latihan menulis | Ada |
| Kuis level (Hiragana/Katakana/Mixed) + listening | Ada |
| Kuis kosakata | Ada |
| Latihan cepat dari huruf dipelajari | Ada (muncul jika `learnedCharacters` tidak kosong) |
| Kamus | Ada (statis) |
| Progres & statistik | Ada |
| Profil, avatar, foto, ganti nama, hapus akun | Ada |
| Misi harian + klaim XP | Ada (misi "lesson" rusak — HIK-001) |
| Streak harian | Ada |
| Papan peringkat | Ada (baca `users` orderBy xp) |
| Tema terang/gelap | Ada |
| Bahasa ID/EN | Ada via slang |
| Notifikasi harian & inaktivitas | Ada |
| Login Google/Apple | Kode ada, UI tidak ada |
| Kanji & Percakapan | Ditampilkan terkunci ("segera hadir") |
| Sinkronisasi SQLite↔Firestore | Tidak ada — SQLite mati |

## Infrastruktur, Tes, & Kualitas
- `analysis_options.yaml`: `flutter_lints`, exclude `lib/gen/**` dan folder platform.
- Tes: `test/screenshot_test.dart` (+ helper `fake_firebase.dart`), file probe `_probe*_test.dart`; folder `test/` untracked di git. Tidak ada unit/integration test bisnis.
- CI/CD: tidak ditemukan workflow di root (perlu verifikasi `.github`).
- Dokumentasi: `README.md` masih template Flutter. Ada `prompt.md` (prompt workflow penilaian UI, bukan dokumentasi produk).

## Aset
- `assets/images/` (logo dll), `assets/audio/` (dideklarasikan di pubspec; isi perlu dicek), `assets/fonts/` (Henny_Penny, Poppins).
- Font `Henny_Penny` dideklarasikan di pubspec — perlu dicek pemakaiannya.
