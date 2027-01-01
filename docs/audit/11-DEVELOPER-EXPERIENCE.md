# 11 — Developer Experience (DX)

Penilaian kemudahan developer baru/berkontributor memahami, menjalankan, mengubah, menguji,
dan merilis aplikasi. Berbasis observasi repo (root, `pubspec.yaml`, `slang.yaml`,
`analysis_options.yaml`, `tool/`, `docs/`, `.git`, platform folder) dan pengalaman menjalankan
`flutter analyze`/`flutter test` selama audit. Tidak ada perubahan kode yang dilakukan.

## 1. Ringkasan & Skor DX (1–5)

| Dimensi | Skor | Alasan singkat |
|---|---|---|
| Onboarding & dokumentasi | 2 | README 645 B masih template; tidak ada panduan setup/Firebase/codegen/signing; `.claude`/AGENTS.md hanya panduan agen |
| Kejelasan arsitektur | 3 | Struktur `layar/widget/provider/layanan/model/data/tema` rapi, tetapi ada layer SQLite mati, 3 TTS, 2 sistem warna, 2 formula XP |
| Setup & build lokal | 3 | Flutter toolchain standar; `google-services.json` tersedia; tetapi release signing lokal tidak terdokumentasi, iOS butuh macOS, rules Firebase tidak ada |
| Feedback loop (analyze/test) | 2 | `flutter analyze` 89 issues (baseline bising), test hanya 5 & semuanya untracked; tidak ada CI |
| Debugging & observability | 2 | Error ditelan `debugPrint`, tanpa crash reporting/analytics, tanpa logging terstruktur; `Firebase.initializeApp` tanpa fallback |
| Kualitas dependensi & toolchain | 2 | 8 dependency tidak terpakai, 61 deprecation `material.dart`, helper tes di `lib/`, font tak terpakai |
| Kolaborasi/Git | 2 | Hanya 1 commit baseline; `test/` untracked; tidak ada `.github`, PR/issue template, atau CONTRIBUTING; root berisi artefak besar |
| **Rata-rata** | **2,3** | Bisa dikerjakan, tetapi butuh banyak pengetahuan tribal; perbaikan murah berdampak besar |

## 2. Alur Onboarding Saat Ini vs Ideal

### 2.1 Yang dialami developer baru sekarang
1. Clone repo → `README.md` hanya template Flutter (`# hikata`, link dokumentasi umum);
   tidak ada instruksi aplikasi, Firebase, codegen, maupun test.
2. `flutter pub get` jalan. `flutter analyze` menghasilkan **89 issues** (0 error, 2 warning,
   87 info) → butuh waktu menilai mana yang relevan.
3. `flutter test` hanya menemukan tes **jika `test/` sudah ada di working tree**; `test/`
   tidak ter-track sehingga clone bersih **tidak menjalankan tes apa pun** (0 test).
4. Firebase: `android/app/google-services.json` ter-track dan `firebase_options.dart` ada,
   tetapi tidak ada `firestore.rules`/`storage.rules`/`.firebaserc`/emulator config
   (HIK-016); developer tidak tahu rules apa yang berlaku atau cara menguji lokal.
5. Build release: `android/app/build.gradle.kts` membaca `android/key.properties` +
   `android/app/release-key.jks`; keduanya ada di mesin pemilik dan di-gitignore
   (`android/.gitignore`). Developer baru tidak punya keystore → langkah signing tidak
   terdokumentasi.
6. iOS: butuh macOS/Pods; `Info.plist` belum memuat izin kamera/foto (HIK-033); platform lain
   (`web`, `linux`, `macos`, `windows`) ada scaffold-nya tetapi `firebase_options.dart:19-33`
   melempar error (belum dikonfigurasi) — potensi kebingungan target platform.
7. Kode: menemukan `database_helper.dart` (tidak diimpor), `layanan_audio` vs
   `layanan_pelafalan` vs TTS di `layar_kamus`, `AppColors` vs `HiKataColors`, dua formula
   level; sangat sulit menebak mana yang kanonik (HIK-004, HIK-032, HIK-024, HIK-025).
8. Testing: harness screenshot (`test/_screenshot_support/fake_firebase.dart`,
   `screenshot_test.dart`) sebenarnya berguna, tetapi untracked dan bernama probe.

### 2.2 Alur ideal yang disarankan
```text
1. README: prasyarat (Flutter 3.50.x/Dart 3.14.x), clone, pub get
2. Setup Firebase (dev project / emulator): letakkan google-services.json; flutterfire config
3. Codegen: slang + build_runner (satu perintah/skrip)
4. flutter run (debug) / run dengan fake data option
5. flutter analyze && flutter test (harus hijau)
6. Build debug apk; build release dengan keystore lokal (langkah terdokumentasi)
7. Baca peta arsitektur + skema data + aturan kontribusi (docs/audit jadi acuan sementara)
```

## 3. Friksi & Perbaikan

| # | Friksi | Bukti | Dampak | Perbaikan | ID |
|---|---|---|---|---|---|
| 1 | README template | `README.md` 645 B `# hikata` | Tidak tahu cara setup/run/test/build | Tulis README lengkap + link `docs/` | HIK-020 |
| 2 | Tanpa CI | tidak ada `.github/`; baseline analyzer 89 issues | Regresi lolos; kualitas bergantung disiplin | Workflow CI analyze/test/build + manifest check | HIK-020, HIK-044 |
| 3 | Test untracked & probe | `test/_probe*_test.dart`, `screenshot_test.dart`, 11 PNG; `git status` untracked | Clone bersih tanpa test; sinyal test tidak kredibel | Commit test berguna, hapus/rename probe, tambah unit/widget/golden | HIK-020 |
| 4 | Baseline analyzer bising | 87 info (61 `material.dart` deprecated), 2 warning `_probeC_test.dart:2,6` | Warning baru tenggelam; sulit menegakkan zero-warning | Migrasi `material_ui` (HIK-044), bereskan warning, aktifkan `--fatal-infos` | HIK-044 |
| 5 | Rules Firebase absen | `firebase.json` hanya blok `flutter`; tidak ada rules/emulator | Tidak bisa uji keamanan lokal; deploy tidak terdokumentasi | Commit rules + emulator + skrip seed + test rules | HIK-016 |
| 6 | Signing tidak terdokumentasi | `android/key.properties` + `release-key.jks` lokal, gitignored | Developer baru gagal build release | Bagian "Signing" di README + contoh keystore dev + checklist CI secret | HIK-020 |
| 7 | Codegen tidak terdokumentasi | `slang.yaml` → `lib/gen/strings.g.dart` (145 KB, excluded analyze); `build_runner`/`json_serializable` untuk `user_model_firebase.g.dart` | Lupa generate → error aneh; edit generated manual → tertimpa | Dokumentasikan perintah codegen + jalankan di CI/checklist PR | HIK-020 |
| 8 | Kode mati & duplikasi | `database_helper.dart`; SQLite/crypto/path; 3 TTS; field `totalScore`/`unlockedLevel` mati | Waktu belajar kode terbuang; risiko salah edit | Hapus layer mati, satukan TTS, bersihkan field mati setelah migrasi | HIK-004, HIK-032, HIK-025 |
| 9 | Dependensi tak terpakai | `google_sign_in`, `sign_in_with_apple`, `firebase_storage`, `google_fonts`, `tutorial_coach_mark`, `sqflite`, `crypto`, `path`; font `Henny_Penny` | `pubspec` menyesatkan; build lebih besar; update dependency lebih berat | Putuskan fitur lalu hapus; tambah cek dependency | HIK-014 |
| 10 | Helper tes di `lib/` | `layanan_notifikasi.dart:195-243` | Batas tes/produksi kabur; ikut ter-compile release | Pindah ke `test/`/dev-only | HIK-019 |
| 11 | Error tidak terlihat | Semua service menelan error (`debugPrint`); tanpa crash reporting | Developer buta saat produksi bermasalah | Result/typed error, logging terstruktur, Crashlytics/Sentry | HIK-003, HIK-045 |
| 12 | Debugging startup | `Firebase.initializeApp` tanpa try/catch di `main.dart:23` | Layar putih tanpa jejak | Error boundary + log | HIK-017 |
| 13 | Artefak repo di root | `audit_strings.txt` 908 KB, `design_mockups.html` 58 KB, `original_progres.dart` 29,8 KB, `test_tutorial.dart`, file audit teks kecil, laporan build Gradle ter-track; `AGENTS.md` untracked; working tree Android termodifikasi | Repo bising; `git status` sulit dibaca; risiko commit tak sengaja | `.gitignore` artefak, pindahkan tool/prompt ke `docs/`/`tool/`, bersihkan file ter-track | HIK-020 |
| 14 | Identitas tidak konsisten | package `ppkd_b6`; label Android "HI Kata"; iOS "Hikata"; README `# hikata`; email ulasan "HI Kata" | Bingung nama resmi; search kode sulit | Tetapkan nama "HI Kata"; rename package terpisah dan terencana | HIK-040 |
| 15 | i18n workflow tidak terdokumentasi | `slang.yaml` base id fallback id; masih ada hardcode (HIK-018) | Kontributor menambah hardcode atau salah edit generated | Panduan menambah key + larangan literal UI + review checklist | HIK-018 |
| 16 | Tema tidak terdokumentasi | `HiKataColors` vs `AppColors`; light tanpa `textTheme` | Developer memilih warna acak; dark mode rusak | Panduan token tema + contoh penggunaan `context.hiKata` + golden | HIK-024 |
| 17 | Platform membingungkan | Folder `web/linux/macos/windows` ada; konfigurasi Firebase hanya Android/iOS | Waktu terbuang mencoba platform yang tidak didukung | Dokumentasikan target resmi (Android/iOS) & status platform lain | HIK-020 |
| 18 | Pre-existing working tree | File Android modified + `AGENTS.md`/`test/` untracked sejak sebelum audit | Kontributor ragu apa yang boleh diubah | Commit/clean-up terpisah oleh pemilik; jangan campur dengan fitur | HIK-020 |

## 4. Toolchain, Codegen & Konfigurasi

- **Flutter:** 3.50.4 / Dart 3.14.4; `sdk: ^3.11.5`. Tidak ada FVM/version pin; dokumen
  sebaiknya menyebut versi yang dites.
- **Lint:** `analysis_options.yaml` = `flutter_lints` + exclude `lib/gen/**`; belum ada
  aturan tambahan/lint performa; belum ada `dart format` gate.
- **i18n:** `slang.yaml` base `id`, fallback `id`; hasil `lib/gen/strings.g.dart` besar dan
  di-exclude analyzer; jangan edit manual.
- **Serialization:** `json_annotation` + `json_serializable` (generated
  `user_model_firebase.g.dart`); build_runner 2.4.9.
- **Ikon:** `flutter_launcher_icons` (dev), `tool/gen_notif_icon.dart` (4198 B) — satu-satunya
  folder `tool/`.
- **Firebase:** `firebase.json` hanya blok `flutter`; tanpa emulator; `google-services.json`
  ter-track; `firebase_options.dart` menghasilkan error untuk web/macOS.
- **Devtools:** `devtools_options.yaml` ada (18x B), `pubspec.lock` ada.
- **Platform:** Android (Kotlin DSL, Java 17, desugaring), iOS; folder desktop/web ada sebagai
  scaffold default.

## 5. Testing Ergonomics

- Harness screenshot dengan fake Firebase adalah **aset DX terbaik** di repo: memungkinkan
  perubahan UI diverifikasi tanpa project Firebase. Sayangnya untracked, hanya mode terang,
  dan tidak ada golden assertion.
- Hambatan menulis test baru: semua service berupa singleton (`FirebaseDataService.instance`,
  `FirebaseAuth.instance`) dan layar memanggil langsung; belum ada interface/DI yang membuat
  unit test provider/service mudah. Rekomendasi: constructor injection opsional / fake
  implementasi antarmuka untuk test.
- `test/` tanpa struktur (`test/unit`, `test/widget`, `test/golden`) dan tanpa helper test
  umum; `fake_firebase.dart` bisa dijadikan fondasi.
- Tidak ada CI sehingga test tidak pernah dijalankan otomatis pada perubahan.

## 6. Usulan CI & Gate Kontribusi

```yaml
# .github/workflows/ci.yml (usulan)
name: ci
on: [push, pull_request]
jobs:
  verify:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { channel: stable, flutter-version: '3.50.4' }
      - run: flutter pub get
      - run: dart format --output=none --set-exit-if-changed lib test
      - run: flutter analyze --fatal-infos      # setelah HIK-044 bersih
      - run: flutter test --coverage
      - run: dart run slang                      # cek strings.g.dart up-to-date
      - run: dart run build_runner build --delete-conflicting-outputs
      - run: git diff --exit-code                # gagal jika generated/l10n tidak sinkron
      - run: flutter build apk --debug           # smoke build
      - name: Cek manifest debug
        run: grep -q "android.permission.INTERNET" build/app/intermediates/merged_manifests/debug/AndroidManifest.xml
```
Catatan:
- `dart run slang` / `build_runner` adalah usulan; pastikan perintah resmi sesuai versi
  slang di `pubspec.yaml` saat mengadopsi.
- Build release di CI membutuhkan secret keystore (jangan commit); minimal job debug dulu.
- Tambahkan branch protection: PR wajib CI hijau + 1 review; template PR berisi checklist
  (test, screenshot light/dark, i18n, aksesibilitas, migrasi data).
- Rules test (Node + `@firebase/rules-unit-testing`) sebagai job terpisah setelah HIK-016.

## 7. Debugging & Observability untuk Developer

- Saat ini kegagalan Firestore hanya `debugPrint` (tidak terlihat di release) dan UI sering
  menampilkan sukses palsu (HIK-003). Developer tidak bisa mereproduksi bug dari laporan
  pengguna.
- Tidak ada flavor/environment (dev/staging/prod); semua memakai satu project Firebase
  (`google-services.json`). Rekomendasi: `--dart-define`/flavor, emulator lokal untuk dev,
  dan dashboard crash/analytics (HIK-045) dengan redaksi PII.
- `Firebase.initializeApp` tanpa try/catch (HIK-017) → error konfigurasi tampil sebagai layar
  kosong; bungkus dengan layar error + tombol coba lagi.
- `devtools_options.yaml` sudah ada → dokumentasikan penggunaan DevTools (timeline, network,
  memory) dan skenario profiling dasar (`08-PERFORMANCE.md`).

## 8. Dokumentasi yang Perlu Ditulis (Backlog)

| Dokumen | Isi minimal | Prioritas | ID |
|---|---|---|---|
| `README.md` | Ringkasan produk, prasyarat, setup, run, test, build, codegen, struktur folder, link docs | Tinggi | HIK-020 |
| `CONTRIBUTING.md` | Alur branch/commit, checklist PR, standar kode, i18n, tema, test | Tinggi | HIK-020 |
| `docs/SETUP-FIREBASE.md` | Buat project dev, pasang `google-services.json`, rules, emulator, seed, API key restrictions | Tinggi | HIK-016 |
| `docs/SIGNING.md` | Keystore lokal, `key.properties`, build release, secret CI | Sedang | HIK-020 |
| `docs/ARCHITECTURE.md` | Peta layar/provider/service/data (bisa merujuk `docs/audit/02-ARCHITECTURE.md`) | Sedang | HIK-020 |
| `docs/DATA-SCHEMA.md` | Skema Firestore, field, query, indeks, migrasi (merujuk `docs/audit/06-DATABASE-API.md`) | Sedang | HIK-016 |
| `docs/CODEGEN.md` | slang, json_serializable, launcher icons, notif icon | Sedang | HIK-020 |
| `docs/TESTING.md` | Jenis test, cara menjalankan, fake Firebase, emulator, golden | Sedang | HIK-020 |
| `docs/RELEASE.md` | Checklist rilis: versi, changelog, manifest, izin, signing, smoke test | Sedang | HIK-020, HIK-026 |

> `docs/audit/` hasil audit ini bisa menjadi bahan mentah dokumentasi, tetapi sebaiknya
> dirapikan/diringkas ke dokumen hidup di atas daripada meninggalkan audit sebagai satunya
> sumber.

## 9. Definition of Done Kontribusi (Usulan)

- [ ] `flutter analyze` 0 issue (setelah baseline dibersihkan) & `dart format` bersih.
- [ ] Unit/integration test baru untuk logika yang berubah; semua test lulus.
- [ ] Screenshot light + dark untuk perubahan UI (lebar 390; cek 320/360/430).
- [ ] Semua teks lewat `slang`/`context.t`; tidak ada hardcode baru.
- [ ] Semua warna lewat token `context.hiKata`/tema; tidak ada hardcode baru.
- [ ] Ukuran font ≥13 px dan target sentuh ≥44 px untuk elemen baru.
- [ ] Tidak menambah dependency tanpa justifikasi; codegen dijalankan ulang dan sinkron.
- [ ] Perubahan skema data menyertakan migrasi/backfill & aturan rules.
- [ ] `README`/dokumen terkait diperbarui bila mengubah setup/alur.

## 10. Quick Wins DX (Murah, Berdampak)

| Aksi | Effort | Dampak | ID |
|---|---|---|---|
| Tulis ulang README (setup, run, test, codegen, signing, struktur) | S | Sangat tinggi | HIK-020 |
| Commit `test/` yang berguna, hapus/rename probe, hapus warning unused import | S | Tinggi | HIK-020, HIK-044 |
| Tambah CI minimal (`analyze`, `test`, build debug) | S | Tinggi | HIK-020 |
| Pindahkan helper tes notifikasi ke `test/` | S | Sedang | HIK-019 |
| Hapus `database_helper.dart` + dependency mati | S | Sedang | HIK-004, HIK-014 |
| Bersihkan artefak root dari git tracking (setelah persetujuan pemilik) | S | Sedang | HIK-020 |
| Migrasi 61 import `material.dart` → `material_ui` | M | Sedang | HIK-044 |
| Dokumentasi codegen & signing | S | Tinggi | HIK-020 |

## 11. Catatan Audit

- Audit berjalan di Windows; build iOS tidak dapat diverifikasi. `flutter analyze` dan
  `flutter test` dijalankan read-only terhadap working tree yang ada; tidak ada file kode,
  konfigurasi, dependency, atau test yang diubah. Satu-satunya perubahan dari audit adalah
  penulisan file di `docs/audit/`.
- Perubahan user yang sudah ada sebelumnya (file Android build/gradle, `AGENTS.md`, `test/`)
  tidak disentuh dan tetap menjadi tanggung jawab pemilik untuk dirapikan/di-commit.
