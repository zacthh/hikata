# 00 — Index & Executive Summary Audit HI Kata

> Audit read-only terhadap repo Flutter `E:\flutter\hikata` (package `ppkd_b6`, produk "HI Kata").
> Baseline commit: `9408c3d chore: baseline sebelum perbaikan UI`.
> Lingkungan audit: Windows, Flutter 3.50.4 stable, Dart 3.14.4.
> Tidak ada kode aplikasi, konfigurasi, database, atau dependency yang diubah selama audit.

## 1. Ringkasan Eksekutif

Aplikasi ini adalah aplikasi belajar aksara Jepang (Hiragana/Katakana) dengan gamifikasi
(XP, level, streak, misi harian, badge), kuis, kamus statis, papan peringkat, tema gelap/terang,
dan dukungan dua bahasa (ID/EN). Secara fungsional alur utama **sudah berjalan di debug**
(`flutter test` lulus 5/5, 11 screenshot layar berhasil dirender dengan Firebase tiruan),
namun audit menemukan **45 temuan** yang sebagian besar berasal dari:

1. **Kontrak data Firestore yang tidak konsisten** antar penulis dan pembaca
   (`nama` vs `name`, `id` vs `uid`, `created_at_str` ISO vs rentang tanggal format lain).
2. **Error handling yang menelan kegagalan** — hampir semua operasi tulis Firestore
   mengembalikan `void`/`-1` dan hanya `debugPrint`, sementara UI melaporkan sukses.
3. **Kebocoran data pribadi & biaya** — dokumen user berisi email dan foto base64
   dikirim ke semua klien lewat papan peringkat; `quiz_history` dibaca penuh tanpa limit.
4. **Platform release belum siap** — Android `main` manifest tidak punya izin `INTERNET`
   (hanya debug/profile), iOS belum punya deskripsi izin kamera/foto padahal `image_picker`
   dipakai, dan nama aplikasi berbeda antar platform.
5. **Utang teknis & repo** — layer SQLite mati, dependency tak terpakai, 61 info deprecated
   Material API di `lib/`, file sampah di root, tes tidak masuk git, tanpa CI.

### Kesiapan Rilis
| Area | Status | Catatan |
|---|---|---|
| Fungsional debug (Android) | 🟡 Bisa jalan | Alur utama lulus smoke test screenshot; banyak bug logika data |
| Fungsional release Android | 🔴 Blocker | `INTERNET` tidak ada di manifest `main` (HIK-026) |
| iOS | 🔴 Berisiko crash | Info.plist tanpa izin kamera/foto (HIK-033), tanpa entitlement Apple Sign-In |
| Keamanan backend | ⚪ Tidak terverifikasi | Tidak ada `firestore.rules`/`storage.rules` di repo (HIK-016) |
| Privasi data | 🔴 Tidak layak | Email + foto base64 terpapar ke semua klien (HIK-002, HIK-028); hapus akun tidak tuntas (HIK-035) |
| Kualitas kode | 🟡 Cukup | 0 error analyzer; 61 info deprecated di `lib/`; dead code & duplikasi layanan |
| Testing & CI | 🔴 Minim | Hanya smoke/screenshot test (untracked), tidak ada unit/integration test bisnis, tanpa CI |

### Distribusi Temuan
| Severity | Jumlah | ID |
|---|---:|---|
| **P0** | 1 | HIK-026 |
| **P1** | 6 | HIK-001, HIK-002, HIK-027, HIK-028, HIK-033, HIK-035 |
| **P2** | 24 | HIK-003 s.d. HIK-017, HIK-022, 023, 024, 029, 031, 032, 034, 037, 038 |
| **P3** | 14 | HIK-018–021, HIK-025, HIK-030, HIK-036, HIK-039–045 |
| **Total** | **45** | |

| Confidence | Jumlah | ID |
|---|---:|---|
| Confirmed | 42 | seluruhnya kecuali di bawah |
| Likely | 2 | HIK-025, HIK-026 (sumber terkonfirmasi; dampak release Likely) |
| Unverified | 1 | HIK-016 |

### 5 Temuan Paling Mendesak
1. **HIK-026 (P0, Likely)** — `android/app/src/main/AndroidManifest.xml` tidak mendeklarasikan
   `android.permission.INTERNET`; izin hanya ada di `src/debug` dan `src/profile`. Manifest
   plugin Firebase inti yang diperiksa (`firebase_core`, `firebase_auth`, `cloud_firestore`)
   juga tidak menambahkannya. Build release Android hampir pasti tidak bisa mengakses Firebase.
2. **HIK-027 + HIK-028 (P1, Confirmed)** — Papan peringkat membaca `user['nama']` padahal
   dokumen disimpan dengan field `name`, dan `user['id']` padahal tidak ada `id` di dokumen.
   Akibatnya semua nama jadi fallback "Pengguna", highlight user sendiri tidak pernah aktif,
   user tanpa field `xp` hilang dari daftar, dan seluruh dokumen (termasuk `email` dan
   `photoUrl` base64) dikirim ke setiap pembaca.
3. **HIK-001 (P1, Confirmed)** — Misi harian "lesson" tidak pernah selesai karena query
   `created_at_str` membandingkan string ISO (`2027-01-01T…`) dengan batas `2027-01-01-23:59:59`.
   Akibatnya satu dari tiga misi harian mati permanen.
4. **HIK-002 + HIK-035 (P1, Confirmed)** — Foto profil disimpan base64 di dokumen user
   (maks 1 MiB Firestore, memperbesar setiap pembacaan leaderboard), dan hapus akun hanya
   menghapus dokumen user tanpa subkoleksi; kegagalan hapus akun Auth (requires recent login)
   ditelan lalu fallback logout.
5. **HIK-033 (P1, Confirmed)** — iOS memakai `image_picker` (kamera & galeri) tetapi
   `Info.plist` tidak memuat `NSCameraUsageDescription`/`NSPhotoLibraryUsageDescription`;
   memilih foto akan menghentikan aplikasi di iOS.

## 2. Peta Dokumen Audit

| File | Isi |
|---|---|
| `00-INDEX.md` | Dokumen ini: ringkasan eksekutif, distribusi, cara baca |
| `01-PROJECT-OVERVIEW.md` | Identitas app, tujuan produk, dependency, entry point, peta layar, model data |
| `02-ARCHITECTURE.md` | Arsitektur layer, state management, service, alur data, navigasi, i18n, tema |
| `03-FINDINGS-REGISTRY.md` | **Registry tunggal 45 temuan** (ID, severity, confidence, bukti, dokumen) |
| `04-BUGS.md` | Detail bug fungsional & logika bisnis |
| `05-SECURITY.md` | Privasi, auth, rules, paparan data, hardening |
| `06-DATABASE-API.md` | Skema Firestore, kontrak field, query, indeks, integritas, SQLite mati |
| `07-FRONTEND-UIUX.md` | Design system, review screenshot, aksesibilitas, i18n, dark mode |
| `08-PERFORMANCE.md` | Read/write amplification, query tak terbatas, aset, animasi, memori |
| `09-TESTING.md` | Hasil `flutter analyze`, `flutter test`, inventaris tes, celah & rencana tes |
| `10-TECH-DEBT.md` | Dead code, dependency mati, duplikasi, file sampah, deprecated API |
| `11-DEVELOPER-EXPERIENCE.md` | Setup, codegen, CI, repo hygiene, dokumentasi, onboarding |
| `12-REMEDIATION-ROADMAP.md` | Roadmap perbaikan bertahap (gelombang, effort, dependency, acceptance criteria) |
| `13-AUDIT-STATE.md` | Checkpoint proses audit & status akhir |

## 3. Metodologi & Legenda

### Yang Dikerjakan
- Inventaris seluruh `lib/` (77 file Dart), `test/`, aset, konfigurasi Android/iOS, root files.
- Pembacaan kode bertarget pada seluruh layar, widget, provider, layanan, model, data statis.
- Verifikasi silang data statis: Hiragana 16 grup / 92 karakter; Katakana 16 / 92;
  `ScriptGuideData` 8 item; kosakata 49 entri.
- Grep pemakaian dependency, string hardcoded, ukuran font kecil, tombol <44 px,
  `GestureDetector`, TTS, query Firestore, dan SharedPreferences.
- `flutter analyze` dan `flutter test --reporter compact`.
- Inspeksi manifest Android (main/debug/profile + merged debug) dan `ios/Runner/Info.plist`,
  serta manifest Android plugin Firebase di pub cache.
- Peninjauan screenshot hasil tes (`test/_screenshots/01..11.png`, 780 px @ DPR 2 = 390 dp).
- **Tidak** dilakukan: build release, verifikasi Firebase Console (rules/index), uji di
  perangkat fisik, audit `lib/gen/strings.g.dart` baris-per-baris (hanya dipakai via API).

### Severity
| Level | Definisi operasional |
|---|---|
| **P0** | Blocker rilis: aplikasi tidak berfungsi di target utama / kehilangan data / security kritis |
| **P1** | Fitur utama rusak, kebocoran data pribadi, korupsi data signifikan, crash platform |
| **P2** | Bug logika/UX penting, biaya/performa signifikan, risiko keamanan sedang |
| **P3** | Kosmetik, aksesibilitas minor, maintainability, tech debt, kebersihan |

### Confidence
- **Confirmed** — terbukti langsung dari kode/konfigurasi dengan alur yang jelas; tidak
  membutuhkan asumsi eksternal.
- **Likely** — bukti sumber kuat, tetapi dampak runtime bergantung kondisi yang belum diuji
  (mis. merged manifest release, data migrasi).
- **Unverified** — tidak dapat diverifikasi dari repo (mis. aturan Firestore di console).

### Batasan Audit
- `test/` dan `AGENTS.md` adalah file untracked milik user; audit tidak mengubahnya.
- Perubahan lokal user sebelum audit pada `android/app/build.gradle.kts`,
  `android/gradle.properties`, `android/gradle/wrapper/gradle-wrapper.properties`,
  `android/settings.gradle.kts`, dan `android/build/reports/problems/problems-report.html`
  dibiarkan apa adanya.
- Tidak ada perubahan kode aplikasi yang dilakukan. Seluruh rekomendasi ada di
  `12-REMEDIATION-ROADMAP.md`.
