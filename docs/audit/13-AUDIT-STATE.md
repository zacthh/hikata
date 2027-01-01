# 13 — Audit State (Final)

**Status audit:** **SELESAI / FINAL** — fase audit read-only selesai dan seluruh dokumen
`docs/audit/00..13` telah ditulis. Tidak ada perubahan kode aplikasi, database, konfigurasi,
dependency, atau file tes. Mulai fase remediasi membutuhkan persetujuan pemilik produk dan
sesi terpisah (lihat `12-REMEDIATION-ROADMAP.md`).

## 1. Identitas Audit

| Item | Keterangan |
|---|---|
| Repo | `E:\flutter\hikata` (aplikasi belajar bahasa Jepang "HI Kata", package `ppkd_b6`) |
| Basis kode | commit `9408c3d` ("chore: baseline sebelum perbaikan UI") + working tree lokal |
| Lingkungan | Windows; Flutter 3.50.4 / Dart 3.14.4 |
| Tanggal penutupan | 2027-01-01 |
| Sifat | Read-only audit, evidence-based; hanya menulis ke `docs/audit/` |
| Jumlah temuan | **45** (HIK-001..HIK-045) |

## 2. Hasil Utama

### 2.1 Distribusi Temuan

| Severity | Jumlah | ID |
|---|---|---|
| **P0** | 1 | HIK-026 |
| **P1** | 6 | HIK-001, HIK-002, HIK-027, HIK-028, HIK-033, HIK-035 |
| **P2** | 24 | HIK-003–HIK-017 (15), HIK-022, HIK-023, HIK-024, HIK-029, HIK-031, HIK-032, HIK-034, HIK-037, HIK-038 (9) |
| **P3** | 14 | HIK-018, HIK-019, HIK-020, HIK-021, HIK-025, HIK-030, HIK-036, HIK-039, HIK-040, HIK-041, HIK-042, HIK-043, HIK-044, HIK-045 |
| **Total** | **45** | |

Confidence: **Confirmed 42**, **Likely 2** (HIK-025 formula level di dead code; HIK-026
manifest `main` tanpa `INTERNET` dengan dampak release belum di-build), **Unverified 1**
(HIK-016: rules Firestore/Storage tidak ada di repo, tidak bisa diverifikasi).

### 2.2 Risiko Teratas

1. **HIK-026 (P0, Likely):** Android `main` manifest tanpa `INTERNET`; hanya `debug`/`profile`;
   merged debug memuat, merged release belum dibuat → rilis berisiko tidak bisa jaringan.
2. **HIK-028 (P1):** leaderboard mengirim dokumen `users` penuh → email + foto base64 ke
   setiap pembaca.
3. **HIK-002 (P1):** foto profil base64 di dokumen Firestore → batas 1 MiB, payload besar,
   PII tersebar.
4. **HIK-035 (P1):** hapus akun tidak menghapus subkoleksi dan menelan kegagalan Auth →
   kepatuhan privasi & data yatim.
5. **HIK-033 (P1):** iOS Info.plist tanpa `NSCameraUsageDescription`/
   `NSPhotoLibraryUsageDescription` (image_picker) dan tanpa entitlement Apple.
6. **HIK-027 (P1):** mismatch field leaderboard (`nama`/`id` vs `name`/`uid`) → highlight mati,
   user tanpa `xp` hilang.
7. **HIK-001 (P1):** misi lesson tidak pernah selesai karena format `created_at_str` ISO vs
   batas tanggal `-23:59:59`.
8. **HIK-016 (P2, Unverified):** tidak ada rules di repo → keamanan backend tidak dapat
   dinilai; risiko terbesar yang belum terverifikasi.
9. **HIK-003 (P2):** semua kegagalan Firestore ditelan → sukses palsu, data hilang.
10. **HIK-024 (P2):** tema terang tanpa `textTheme`, gradient no-op, warna hardcode →
    dark mode rusak.

## 3. Status Dokumen (Semua Final)

| File | Isi | Status |
|---|---|---|
| `00-INDEX.md` | Indeks audit, ringkasan eksekutif, peta dokumen, koreksi skema ID; data `ScriptGuideData` dikoreksi menjadi **8 item** | Selesai |
| `01-PROJECT-OVERVIEW.md` | Ringkasan produk, fitur, pengguna, alur, inventaris | Selesai |
| `02-ARCHITECTURE.md` | Arsitektur, alur, layanan, data, platform; catatan `key.properties` dikoreksi (file ada lokal, gitignored, tidak di repo) | Selesai |
| `03-FINDINGS-REGISTRY.md` | Registry final 45 temuan (ID, severity, confidence, bukti, root cause, impact, rekomendasi, effort, test case) | Selesai |
| `04-BUGS.md` | Domain bug fungsional/logika bisnis + regression watchlist | Selesai |
| `05-SECURITY.md` | Keamanan & privasi, ancaman, PII, rules target, checklist hardening | Selesai |
| `06-DATABASE-API.md` | Skema Firestore, query/index, katalog method, SQLite mati, migrasi | Selesai |
| `07-FRONTEND-UIUX.md` | 11 screenshot + kode, skor visual (light), aksesibilitas, tema, target `prompt.md` | Selesai |
| `08-PERFORMANCE.md` | Beban baca/tulis Firestore, payload, startup, render, rencana pengukuran | Selesai |
| `09-TESTING.md` | Hasil analyze/test, celah pengujian, peta test per ID, usulan CI | Selesai |
| `10-TECH-DEBT.md` | Utang teknis, duplikasi/kode mati, dependency, repo, urutan pembayaran | Selesai |
| `11-DEVELOPER-EXPERIENCE.md` | DX onboarding, friksi, skor DX, usulan README/CI/codegen | Selesai |
| `12-REMEDIATION-ROADMAP.md` | Gelombang W0–W4 untuk 45 ID, dependensi, gate verifikasi, risiko | Selesai |
| `13-AUDIT-STATE.md` | Dokumen ini — status final audit | Selesai |

## 4. Verifikasi yang Dijalankan

| Pemeriksaan | Hasil | Catatan |
|---|---|---|
| `flutter analyze` | **89 issues: 0 error, 2 warning, 87 info** | 61 info = deprecation `material.dart` di `lib/`; 2 warning di `test/_probeC_test.dart:2,6` (unused import) |
| `flutter test --reporter compact` | **5 lulus, 0 gagal** | Semua `test/` untracked; isi = probe font/canvas/minimal + screenshot harness |
| Screenshot harness | **11 PNG** di `test/_screenshots/01..11.png` (lebar 780 px) | Data palsu (`fake_firebase.dart`), light mode saja |
| Inventaris `lib/` | 77 file `.dart` | Termasuk `lib/gen/strings.g.dart` (±145 KB) |
| Data statis | Hiragana 16 grup / 92 karakter; Katakana 16/92; `ScriptGuideData` **8 item**; kosakata 49 entri; audio hanya 3 SFX wav | Diverifikasi silang dari file data & aset |
| Manifest Android | `main` tanpa `INTERNET`; `debug`/`profile` ada; kontrol plugin Firebase tidak menambah; merged debug ada; **merged release belum dibangun** | Dasar HIK-026 (Likely) |
| iOS `Info.plist` | Tanpa `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, entitlement Apple Sign-In | HIK-033 |
| Rules Firebase | Tidak ada `firestore.rules`, `storage.rules`, `.firebaserc`; `firebase.json` hanya blok `flutter` | HIK-016 (Unverified) |
| Signing | `android/key.properties` (85 B) & `android/app/release-key.jks` (2730 B) ada lokal, gitignored; `android/app/google-services.json` ter-track | Dicatat di `02`/`05`/`11` |
| Git | Audit hanya menambah `docs/audit/*`; perubahan user pra-audit tidak disentuh | Lihat §6 |

## 5. Keterbatasan, Blocker & Sisa Risiko

1. **Rules Firestore/Storage tidak ada di repo (HIK-016, Unverified).** Keamanan backend
   tidak dapat dibuktikan. Blocked sampai pemilik mengekspor rules dari Firebase Console dan
   menyediakan akses uji emulator.
2. **Merged manifest release belum dibangun (HIK-026, Likely).** Dampak P0 sangat mungkin
   tetapi belum diverifikasi runtime; perlu `flutter build appbundle/apk --release` dan
   smoke test perangkat.
3. **iOS tidak dapat diuji di Windows.** Perilaku `image_picker`, TTS, notifikasi, dan
   Apple Sign-In di iOS hanya dapat diverifikasi di macOS/device.
4. **Tidak ada profiling runtime** (Flutter DevTools, Firebase usage) — temuan performa
   berbasis analisis kode; baseline diperlukan sebelum/sesudah optimasi.
5. **Screenshot hanya 11 layar, light mode, data palsu.** Layar auth/reset/splash/menulis/
   pengalaman/tentang tidak dipotret; dark mode, lebar 320/360/430, text scale belum diuji.
6. **Data produksi tidak diperiksa.** Ukuran riwayat kuis, isi dokumen user lama (field
   `xp`/`level`), ukuran foto base64, dan pemakaian rules nyata tidak diketahui.
7. **Tidak ada akses ke Firebase Console/Google Cloud** → API key restriction, App Check,
   email verification template, dan billing usage tidak diverifikasi.
8. **Working tree pra-audit kotor** (file Android termodifikasi, `AGENTS.md`, `test/`
   untracked) — bukan hasil audit; perlu diputuskan pemilik sebelum commit/rilis.

## 6. Kepatuhan terhadap Aturan Audit

- Tidak ada perubahan pada kode aplikasi (`lib/`), aset, database, konfigurasi platform,
  `pubspec.yaml`, atau file tes.
- Satu-satunya tulisan ke repo: file Markdown di `docs/audit/` (00–13).
- Tidak ada commit/push/deploy/perintah destruktif.
- Perubahan user yang sudah ada sebelumnya tidak disentuh (modified Android files, untracked
  `AGENTS.md`, `test/`).
- Semua temuan memiliki bukti file:baris/simbol di `03-FINDINGS-REGISTRY.md`; status
  Confirmed/Likely/Unverified dipisahkan; tidak ada temuan tanpa ID baru di luar 001–045
  (catatan tambahan tanpa ID dijelaskan eksplisit di narasi).

## 7. Skema ID & Konsistensi

- Skema ID final di semua dokumen: **HIK-001..HIK-045** (tidak ada ID di luar rentang).
- Rotasi/pemetaan dari draft awal sudah diterapkan di `00`, `02`, `03`: `026→027`, `027→028`,
  `028→029`, `029→030`, `030→031`, `031→032`, `032→033`, `033→026`; ID lain tetap.
- Koreksi severity: HIK-040 dan HIK-041 = **P3** (bukan P2).
- Koreksi fakta: `ScriptGuideData` = **8 item** (bukan 9); banner panduan menulis "+5 XP"
  padahal kode/kartu +20 XP (dicatat di HIK-038/07); `key.properties`/`release-key.jks` ada
  lokal gitignored, bukan "tidak ada"; `google-services.json` ter-track.

## 8. Langkah Berikutnya (untuk Pemilik Produk)

1. Setujui ruang lingkup & urutan gelombang di `12-REMEDIATION-ROADMAP.md`.
2. Mulai **W0** (7 temuan: HIK-026, 033, 028, 027, 001, 002, 035): perbaiki manifest, iOS
   izin, leaderboard, tanggal misi, foto, hapus akun.
3. Siapkan akses Firebase Console/emulator untuk aturan (HIK-016) — blocker verifikasi
   keamanan dan sebagian W0 (Storage/delete).
4. Jalankan build release Android + uji perangkat untuk menutup status Likely HIK-026.
5. Setelah W0, lanjut W1 (fondasi error/auth/rules) sebelum W2–W4; lihat gate verifikasi
   per gelombang.

## 9. Checklist Penutupan

- [x] Inventaris repo, aset, konfigurasi platform, dependency.
- [x] Pembacaan bertarget seluruh layar, widget, provider, layanan, model, data statis.
- [x] Verifikasi silang data statis (kana, panduan, kosakata, aset).
- [x] `flutter analyze` & `flutter test` dijalankan dengan hasil tercatat.
- [x] 11 screenshot dirender & direview (light mode, data palsu).
- [x] Inspeksi manifest Android (main/debug/profile + merged debug) & Info.plist iOS.
- [x] Skema Firestore & katalog API dipetakan lengkap.
- [x] Semua temuan diberi ID unik, severity, confidence, bukti, rekomendasi, test case.
- [x] Registry difinalkan: 45 item; distribusi P0=1, P1=6, P2=24, P3=14; Confirmed 42,
      Likely 2, Unverified 1.
- [x] Semua dokumen 00–13 ditulis; indeks & silang-rujukan konsisten.
- [x] Tidak ada perubahan kode aplikasi; hanya `docs/audit/`.
- [ ] Remediasi dikerjakan (di luar fase audit ini).
