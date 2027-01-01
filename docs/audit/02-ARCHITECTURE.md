# 02 — Arsitektur Aplikasi

## 1. Bentuk Umum

HI Kata adalah aplikasi Flutter monolitik tanpa lapisan domain/repository formal. Pola yang
dipakai: **UI StatefulWidget → Provider (ChangeNotifier) / singleton service statis → Firebase
(Firestore + Auth) + SharedPreferences**. Tidak ada router bernama, tidak ada DI container,
tidak ada generated model untuk Firestore (map mentah `Map<String, dynamic>`), dan tidak ada
pemisahan environment (dev/prod).

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ lib/main.dart                                                                │
│  NotificationService.init → PronunciationService.init → ThemeService.init    │
│  → Firebase.initializeApp → baca locale prefs → MultiProvider                 │
└───────────────┬──────────────────────────────────────────────────────────────┘
                │
                ▼
┌───────────────────────────── UI LAYAR (lib/layar) ──────────────────────────┐
│ Splash → Onboarding → Auth (login/daftar/reset) → TataUtama (4 tab)          │
│ TataUtama: [Beranda/Dasbor] [Kamus] [Progres] [Profil]  (IndexedStack)       │
│ Turunan: Hiragana, Katakana, Tabel Huruf, Panduan Aksara, Latihan Menulis,  │
│ Kuis (level/kosakata), Hasil Kuis, Papan Peringkat, Pengalaman, Tentang,    │
│ Syarat & Ketentuan                                                           │
└───────────────┬──────────────────────────────────────────────────────────────┘
                │ context.watch/read, Navigator.push, panggilan service langsung
                ▼
┌──────────── STATE (lib/provider) ───────────┐   ┌──── WIDGET (lib/widget) ─────┐
│ AuthProvider      (ChangeNotifier)          │   │ Dasbor: HeaderDasbor,        │
│ ProfileProvider   (ChangeNotifier)          │   │   MisiHariIniWidget,         │
│ MissionProvider   (ChangeNotifier)          │   │   LatihanCepatCard           │
│ TranslationProvider (dari slang)            │   │ Belajar: KontenGrup,         │
└───────────────┬─────────────────────────────┘   │   KartuHuruf, SheetDetail,   │
                │                                 │   KartuPanduanAksara, dll    │
                ▼                                 └──────────────────────────────┘
┌──────────────────────── LAYANAN (lib/layanan) ──────────────────────────────┐
│ FirebaseDataService (singleton, Firestore CRUD)                              │
│ FirebaseAuthService (Auth)                                                   │
│ ProgressService (static: progres, streak, submit kuis, learned)              │
│ AudioService (static: AudioPlayer + FlutterTts #1)                           │
│ PronunciationService (static: FlutterTts #2)                                 │
│ NotificationService (static: flutter_local_notifications)                    │
│ ThemeService (static ValueNotifier<ThemeMode>)                               │
└───────────────┬──────────────────────────────────────────────────────────────┘
                ▼
┌─────────────── DATA & MODEL ───────────────┐   ┌──────── EKSTERNAL ──────────┐
│ data/* (hiragana, katakana, kuis, kosakata,│   │ Firebase Auth (email/pass,   │
│ panduan aksara — statis di kode)           │   │  Google/Apple tak terpakai)  │
│ model/* (UserModelFirebase, AppProgress…,  │   │ Cloud Firestore (users/{uid})│
│  Kosakata, model_karakter)                 │   │ SharedPreferences (prefs lokal│
│ database/database_helper.dart (SQLITE MATI)│   │  theme, bahasa, reminder, dll)│
└────────────────────────────────────────────┘   └──────────────────────────────┘
```

## 2. Bootstrap & Lifecycle (`lib/main.dart`)

Urutan `main()` (baris 18–64):
1. `WidgetsFlutterBinding.ensureInitialized()` (`main.dart:19`).
2. `NotificationService.init()` (`:20`) — inisialisasi plugin, set timezone `Asia/Jakarta`,
   channel Android `@drawable/ic_notif`; **iOS meminta izin notifikasi saat init**.
3. `PronunciationService.init()` (`:21`) — TTS `ja-JP`.
4. `ThemeService.init()` (`:22`) — baca `app_theme_mode` dari prefs.
5. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` (`:23`) —
   **tanpa try/catch** (HIK-017).
6. Baca `selected_language` (default `id`), set locale slang (`main.dart:25-27`).
7. `NotificationService.scheduleInactivityReminder()` (`main.dart:29`) dan ikut dipanggil
   lagi setiap `AppLifecycleState.resumed` lewat observer (`main.dart:31-42`).
8. `MultiProvider`: `AuthProvider`, `ProfileProvider()..loadProfileData()`,
   `MissionProvider()..loadMissions()`, `TranslationProvider` (`main.dart:45-57`).
9. `MaterialApp` `home: SplashScreen()` dengan tema `AppThemes.light/dark`
   dan `themeMode` dari `ThemeService` (`main.dart:59-95`).

Konsekuensi arsitektural:
- Provider dipasang sekali di root dan tidak pernah di-reset otomatis saat logout selain lewat
  `ProfileProvider.clear()` manual (HIK-008).
- `AuthProvider` constructor berlangganan `authStateChanges` tanpa `cancel()` (HIK-043) —
  umur provider = umur app, tetapi berpotensi bocor di test/rebuild provider.
- Splash selalu menunggu 4 detik tetap (`layar_splash.dart:49`, HIK-013) lalu memilih route
  berdasarkan `FirebaseAuth.currentUser` dan flag prefs.

## 3. State Management

| Provider | File | Tanggung jawab | Catatan |
|---|---|---|---|
| `AuthProvider` | `lib/provider/provider_autentikasi.dart` | Login/daftar/reset, error message, `userModel` | `authStateChanges.listen` di constructor; `_loadUserData` memanggil `getUserData` (baca `users/{uid}`) |
| `ProfileProvider` | `lib/provider/provider_profil.dart` | Profil, XP, level, statistik, progres, badge, script guide | `loadProfileData()` melakukan 4 pembacaan (`getUser`, `getStreak`, `getQuizStats`, `getProgress`) padahal `getProgress` sendiri membaca ulang user (HIK-011) |
| `MissionProvider` | `lib/provider/provider_misi.dart` | 3 misi harian | `loadMissions()` membaca `claimed_missions`, `users` (streak), `learned_characters`, lalu **`getQuizHistory` seluruh koleksi** (HIK-012) |
| `TranslationProvider` | dari `slang` | Bahasa aktif | Disimpan di `SharedPreferences` key `selected_language`; bahasa diubah lewat `LocaleSettings.setLocaleRaw` (`layar_profil.dart:422`) |

State lokal layar memakai `setState`; tidak ada state management untuk kuis (state ada di
`State` layar `QuizScreen`) sehingga hasil/quest tidak terpusat.

## 4. Layanan (Services)

### 4.1 `FirebaseDataService` (`lib/layanan/firebase_data_service.dart`)
Singleton `FirebaseDataService.instance` (retrieve `FirebaseFirestore.instance`), seluruh method
menangkap `catch (e) { debugPrint(...) }` dan mengembalikan default (`[]`, `0`, `-1`, `null`,
`false`) atau `void`. Tidak ada exception yang naik ke UI (HIK-003). Method utama:

| Method | Baris | Objek | Return / efek |
|---|---|---|---|
| `getUser(uid)` | 18–27 | `users/{uid}` | Map atau null |
| `updateAvatar` | 30–38 | `users/{uid}.avatar` | void |
| `updateName` | 40–48 | `users/{uid}.name` | void |
| `uploadProfilePicture` | 50–66 | baca file → base64 → `users/{uid}.photoUrl` | data URL atau null |
| `deleteUser(uid)` | 68–75 | hapus **dokumen** `users/{uid}` saja | bool |
| `getProgress(uid)` | 78–80 | alias `getUser` | Map |
| `getTopUsersByXp(limit=50)` | 82–94 | `users` orderBy `xp` desc | `doc.data()` tanpa id |
| `addXp(uid, xp)` | 96–122 | transaksi `xp`, `level` | void |
| `updateProgress` | 124–142 | `hiragana_percent`, `katakana_percent`, `hiragana_level`, `katakana_level` | void |
| `updateScriptGuideLevel` | 144–153 | `script_guide_level` | void |
| `insertQuizHistory` | 159–179 | subkoleksi `quiz_history` | void |
| `getQuizStats` | 181–223 | baca semua `quiz_history` | map agregat |
| `getQuizHistory` | 225–246 | baca semua `quiz_history` orderBy `created_at` desc, ubah `created_at` → ISO string | list map |
| `getStreak` | 252–254 | alias `getUser` | Map |
| `updateStreak` | 256–271 | `last_study_date`, `current_streak`, `best_streak` | void |
| `markCharacterAsLearned` | 277–299 | get lalu set `learned_characters/{character}` | 1 / -1 |
| `getLearnedCharacters` | 301–315 | baca seluruh `learned_characters` | list string |
| `isCharacterLearned` | 317–330 | cek dokumen | bool |
| `hasLearnedCharacterOn` | 332–346 | query `created_at_str` rentang `$dateStr-00:00:00` s.d. `$dateStr-23:59:59` | bool (rusak, HIK-001) |
| `claimMission` | 352–384 | cek dok → set → `addXp` (non-atomik) | 1 / -1 |
| `getClaimedMissions` | 386–401 | filter `date == date` | list tipe |
| `getTotalMissionXP` | 403–419 | baca semua `claimed_missions` | int |
| `updateSrsStat` | 425–462 | transaksi `srs_stats/{character}` | void |
| `getSrsStats` | 464–476 | baca semua `srs_stats` | list (tidak pernah dipakai, HIK-042) |
| `unlockAchievement` | 481–499 | `achievements/{id}` | void |
| `getUnlockedAchievements` | 501–513 | baca semua `achievements` | list id |

### 4.2 `FirebaseAuthService` (`lib/layanan/firebase_auth_service.dart`)
`registerWithEmail` (53), `loginWithEmail` (70), `signInWithGoogle` (86), `signInWithApple` (108),
`getUserData` (136), `checkEmailExists` (148–160, membaca koleksi `users`), `sendPasswordResetEmail`
(162), `signOut` (170). Google/Apple tidak pernah dipanggil dari UI (HIK-014).

### 4.3 `ProgressService` (`lib/layanan/layanan_progres.dart`)
API statis:
- `getProgress()` (13–44): baca user + `getQuizStats` + `getAndUpdateStreak()` **tanpa
  `forceActivity`** (efek samping reset streak/kosongkan `last_study_date` saat baca, HIK-011).
- `handleQuizSubmission()` (60–96): insert history → update streak (force) → addXp 20 atau 30 →
  jika lulus (≥80%) dan `levelIndex + 1 == currentUnlocked`, buka level berikutnya.
- `getAndUpdateStreak()` (98–163): state machine tanggal `yyyy-MM-dd`; jika aktif berturut
  hari `forceActivity` menambah 1; jika putus dan tidak force → reset ke 0 dan menulis `''`.
- `markCharacterAsLearned()` (165–191): tandai, hitung persen karakter terhadap seluruh
  `allTableChars`, update progress, `addXp(uid, 5)` (label UI bilang +10, HIK-030).
- `updateSrsStat()` (212–216) dan `getSrsStats()` (219–223): wrapper; hanya yang pertama dipakai.

### 4.4 Layanan lain
- `AudioService` (`layanan_audio.dart`): `AudioPlayer` statis `_audioPlayer` & `_sfxPlayer`,
  `FlutterTts` statis #1; `playAudio`, `playAudioWithFeedback`, `getAudioPathForChar`,
  `getCharFromAudioPath` (mencari Hiragana lalu Katakana). Cabang pemutaran file mp3 tidak
  pernah tercapai karena bug `char.isNotEmpty` (HIK-015).
- `PronunciationService` (`layanan_pelafalan.dart`): `FlutterTts` statis #2 khusus `speak()`.
- `NotificationService` (`layanan_notifikasi.dart`): **singleton statis** dengan `FlutterLocalNotificationsPlugin`
  (bukan via provider); `init`, `requestPermissions`, `scheduleDailyReminder`, `scheduleInactivityReminder`,
  `showTestNow`, `showTestScheduled`, `cancelAll`.
- `ThemeService` (`layanan_tema.dart`): `ThemeMode` + persistensi `app_theme_mode`.
- `layar/kamus/layar_kamus.dart` membuat `FlutterTts` sendiri di State (instance #3, HIK-032).

## 5. Alur Data Kunci

### 5.1 Belajar karakter
```
Tap kartu huruf (KontenGrup._buildGrid, konten_grup.dart:222-234)
  ├─ PronunciationService.speak(character)                 (TTS #2)
  └─ await ProgressService.markCharacterAsLearned(char)    (TANPA konfirmasi user, HIK-034)
        ├─ markCharacterAsLearned → set learned_characters/{char} (HIK read-then-write)
        ├─ hitung persen H/K dari seluruh allTableChars
        ├─ updateProgress(percent H/K, level H/K saat ini)
        └─ addXp(uid, 5)  → transaksi xp/level
  → onCharTap membuka SheetDetailHuruf (audio, info, latihan menulis)
```
Kartu menampilkan state `isLearned`; grid kuis per level terkunci sampai **semua karakter
di grup** ditandai learned (`progress >= 1.0`, `konten_grup.dart:239-246`). Konsekuensi:
sekadar membuka kartu (bukan benar-benar menghafal) sudah memenuhi syarat kuis.

### 5.2 Kuis level
```
KontenGrup._buildKuisIntro → QuizScreen(mode, levelIndex, isListening)
  → QuizData.generateLevelQuiz(...)            (data statis, HIK-007 untuk latihan cepat)
  → per soal: cek jawaban, SFX, ProgressService.updateSrsStat (write-only, HIK-042)
  → selesai: QuizResultScreen(score,total,mode,levelIndex,isListening)
        ├─ _saveHighScore() di initState:
        │    ProgressService.handleQuizSubmission(...)
        │      ├─ insertQuizHistory
        │      ├─ getAndUpdateStreak(forceActivity:true)
        │      ├─ addXp(20 | 30)
        │      └─ jika lulus & levelIndex+1 == unlocked → updateProgress(level + 1)
        ├─ profileProv.refresh() (4+ read)
        └─ jika unlockedNew → dialog "level terbuka"
  → tombol lanjut: normal → QuizScreen(listening) → selesai → Navigator.pop(true)
    (layar_hasil_kuis.dart:551-568)
```
Di panggilan parent `onGoToNextLevel` hanya `_tabController.animateTo(levelIndex + 1)`; state
`_unlockedLevels` di `layar_hiragana`/`layar_katakana` tidak di-reload (HIK-029).

### 5.3 Misi harian
`MissionProvider.loadMissions()` (`provider_misi.dart:50-130`):
- Misi `lesson` (50 XP): `hasLearnedCharacterOn(uid, today)` — query rentang salah (HIK-001).
- Misi `quiz_mixed` (30 XP): `getQuizHistory` (full scan) lalu cek `created_at` string diawali
  `yyyy-MM-dd`, `quiz_type == 'mixed'`, `score/total >= 0.80` (`:82-91`).
- Misi `streak` (20 XP): `current_streak >= 3` (`:93-95`) — setelah 3 hari, misi ini otomatis
  selesai setiap hari (HIK-009).
- Klaim: `claimMission` cek dokumen lalu set lalu `addXp` terpisah, non-atomik (HIK-010).

### 5.4 Login/Daftar/Reset
- **Daftar** (`daftar.dart`): validasi → `AuthProvider.register` (Firebase Auth + buat dokumen
  `users/{uid}`) → jika sukses menunggu 900 ms lalu `pushReplacement(LoginScreen)`
  (`daftar.dart:94-113`, HIK-005) padahal user sudah login.
- **Masuk**: validasi email hanya `contains('@')` (`masuk.dart:247`), `AuthProvider.login` →
  `has_completed_onboarding = true` (`masuk.dart:91`) → `pushReplacement(TataUtama)`.
- **Reset sandi**: `AuthProvider.resetPassword` memanggil `checkEmailExists` (query koleksi
  `users` by email) lalu `sendPasswordResetEmail`; pesan berbeda untuk email ada/tidak ada
  (HIK-006); layout `resizeToAvoidBottomInset:false` + Spacer (HIK-022).

### 5.5 Hapus akun & logout
- Logout (`layar_profil.dart:452-467`): `authProv.logout()`, lalu **`prefs.clear()`** (menghapus
  bahasa, tema, flag onboarding, pengingat, ulasan), `profileProv.clear()`, ke LoginScreen.
- Hapus akun (`layar_profil.dart:521-557`): `deleteUser(uid)` (hapus dokumen users saja) →
  `prefs.clear()`, `profileProv.clear()` → `currentUser.delete()`; jika gagal (requires recent
  login) `catch (_)` → `authProv.logout()`; navigasi ke LoginScreen. Subkoleksi & akun Auth
  dapat tertinggal (HIK-035).

## 6. Navigasi

- Tidak ada named routes/go_router. Semua `Navigator.push(MaterialPageRoute)` ad-hoc.
- Root flow: `SplashScreen` → `pushReplacement` ke salah satu dari `TataUtama`,
  `LoginScreen`, `HomeReasonScreen`, `OnboardingScreen`, `LanguageSelectScreen`
  (`layar_splash.dart:60-85`).
- `TataUtama` memakai `IndexedStack` 4 tab (`dasbor_belajar.dart`, `layar_kamus.dart`,
  `layar_progres.dart`, `layar_profil.dart`) + `NavigationBar` kustom; state tiap tab tinggal
  hidup. Akses tab dari layar lain memakai `TataUtama.of(context)?.setTab(0)`
  (`layar_hasil_kuis.dart:571`).
- Hasil kuis kembali ke pemanggil dengan `Navigator.pop(context, true)` setelah listening quiz;
  parent `KontenGrup` memakai nilai itu untuk `onGoToNextLevel`.
- Back button kustom 38×38 (`GestureDetector`) muncul di banyak layar — masalah aksesibilitas
  dan duplikasi (HIK-021).

## 7. Tema & Desain

- `AppThemes.light` / `AppThemes.dark` di `lib/tema/tema_aplikasi.dart`; font `Poppins` di
  `ThemeData.fontFamily`, `useMaterial3: true`.
- `HiKataColors` adalah `ThemeExtension` dengan palet khusus (`cardBackground`, `textPrimary`,
  `fieldFill`, `softMint`, `backgroundGradient`, dll), diakses via `context.hiKata`.
- **Masalah:** `AppColors.backgroundGradient` warna awal == akhir (`#2E9E5B` → `#2E9E5B`,
  `tema_aplikasi.dart:189-194`), `cardGradient` statis putih (tidak ikut dark), dan
  `AppThemes.light` tidak mengisi `textTheme` sama sekali (`:136-146`) sehingga warna teks
  default light theme bergantung ColorScheme; `HiKataColors.light` tidak punya gradien sendiri
  (HIK-024). Beberapa layar meng-hardcode warna gelap/terang (`Colors.white`,
  `Color(0xFF2E9E5B)`, `AppColors.textPrimary`) sehingga rusak di mode lawan (HIK-024, HIK-038).
- Toggle tema di profil (`_showThemeSheet`/`PemilihModeTema`) memakai `ThemeService`.

## 8. Internasionalisasi (i18n)

- Generator `slang` (`slang.yaml`): `base_locale: id`, fallback `id`, input `assets/i18n`,
  output `lib/gen/` (`strings.g.dart` 145 KB — di-exclude dari analyzer).
- Dua locale: `id`, `en`. `LocaleSettings.setLocaleRaw(langCode)` dipanggil di
  `pilih_bahasa.dart:172-173` dan `layar_profil.dart:422`.
- Banyak string masih hardcoded di widget (HIK-018), termasuk label notifikasi channel,
  email review, tooltip kamus, label "Level $level", `TataUtama` label `'Progres'`, teks
  platform channel `flutter_local_notifications`, dan pesan error mentah `e.toString()`.
- `review_tag` menyimpan hasil terjemahan saat ulasan disimpan (`layar_pengalaman.dart:101`),
  sehingga salah ketika bahasa diganti (HIK-031).
- Teks email review & subjek dalam Bahasa Indonesia tetap (`layar_pengalaman.dart:77-89`).

## 9. Konfigurasi Platform

### Android
- `applicationId`/namespace `com.zacth.hikata` (`android/app/build.gradle.kts:19,31`).
- `minSdk`/`targetSdk`/`compileSdk` dari `flutter.*`; Java 17; `coreLibraryDesugaring` aktif.
- Release signing config dibaca dari `android/key.properties`; file ini ada di working tree
  lokal dan di-gitignore (`android/.gitignore`), bersama `android/app/release-key.jks`
  (gitignored). `android/app/google-services.json` justru ter-track di git. Di mesin tanpa
  `key.properties`, `signingConfigs.getByName("release")` tidak ditemukan (potensi gagal build
  release); build release belum dijalankan pada audit ini.
- Izin di `src/main/AndroidManifest.xml`: `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`,
  `USE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`. **Tidak ada `INTERNET`** (HIK-026).
  `src/debug` dan `src/profile` menambah `INTERNET`.
- Receiver notifikasi `ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver`,
  `ActionBroadcastReceiver` terdaftar (baris 42–57).
- `<queries>` untuk `PROCESS_TEXT` dan `SENDTO mailto` disediakan untuk ulasan email.
- Label aplikasi `HI Kata` (`:10`).
- `build/app/intermediates/merged_manifests/debug/.../AndroidManifest.xml` memuat `INTERNET`
  + `ACCESS_NETWORK_STATE` + `READ_GSERVICES` dari merge debug.

### iOS
- `ios/Runner/Info.plist`: `CFBundleDisplayName` `Hikata`, `CFBundleName` `hikata`, orientasi
  portrait + landscape (iPhone), tanpa deskripsi izin kamera/foto, tanpa entitlement
  Sign in with Apple (HIK-033). `LSRequiresIPhoneOS` true; scene manifest standar Flutter.
- Tidak ada folder `ios/Pods`/`Podfile` yang ditinjau khusus; tidak ada `firestore.rules`.

### Web/Desktop
- Folder `web/`, `windows/`, `macos/`, `linux/` ada dari template. `DefaultFirebaseOptions.currentPlatform`
  hanya mendukung Android & iOS; web/macOS melempar `UnsupportedError` (`firebase_options.dart:19-33`).

## 10. Risiko Arsitektural Utama

| # | Risiko | Bukti | Terkait |
|---|---|---|---|
| A1 | Kontrak data Firestore tersebar sebagai string literal di banyak file, tanpa model/skema bersama | `firebase_data_service.dart`, `provider_profil.dart:82-135`, `layar_papan_peringkat.dart:118-121` | HIK-027, HIK-001, HIK-036 |
| A2 | Error ditelan di lapisan service → UI tidak bisa membedakan sukses/gagal | semua method `FirebaseDataService` | HIK-003, HIK-031, HIK-035 |
| A3 | Tidak ada abstraksi repository/interface → layar memanggil singleton langsung, sulit dites (kecuali fake khusus) | layar memanggil `FirebaseDataService.instance` | 09-TESTING |
| A4 | Dua lapisan persistensi (SQLite mati + Firestore hidup) membingungkan kontributor baru | `database_helper.dart`, `provider_profil.dart:5-6` | HIK-004, HIK-025 |
| A5 | State lokal layar & provider tidak tersinkron setelah aksi async (unlock level, refresh profil) | `layar_hiragana.dart:43-47,243-250`; `layar_katakana.dart:43-46,238-242` | HIK-029, HIK-008 |
| A6 | Layanan statis/global (TTS ×3, AudioPlayer ×2, NotificationService) tanpa disposal/lifecycle terpusat | `layanan_audio.dart`, `layanan_pelafalan.dart`, `layar_kamus.dart:16` | HIK-032, HIK-015 |
| A7 | Konfigurasi platform tidak lengkap untuk release | `AndroidManifest.xml`, `Info.plist`, `build.gradle.kts:55` | HIK-026, HIK-033, HIK-041 |
| A8 | i18n tidak disiplin: string hardcoded + locale disimpan di prefs yang di-`clear()` saat logout | `layar_profil.dart:461`, banyak widget | HIK-018, HIK-031 |
| A9 | Tidak ada observability (crash reporting/analytics) untuk error yang ditelan | tidak ada dependency Crashlytics/Sentry/Analytics | HIK-045 |
| A10 | Tidak ada CI/test bisnis; semua verifikasi manual | root `.github` tidak ada, `test/` untracked | HIK-020, 09-TESTING |
