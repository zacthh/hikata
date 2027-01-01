# 05 — Keamanan & Privasi

> Audit keamanan bersifat **read-only dan statis** dari repo. Tidak ada pengujian penetrasi,
> tidak ada akses ke Firebase Console/production project, dan tidak ada file rules di repo.
> Status aturan backend karena itu **Unverified** (HIK-016). Jangan anggap aplikasi aman
> hanya karena dokumen ini tidak menemukan bukti lain.

## 1. Ringkasan Risiko

| ID | Severity | Conf | Risiko | Vektor / kondisi |
|---|---|---|---|---|
| HIK-026 | P0 | Likely | Release Android tanpa izin `INTERNET` | Ketersediaan: semua fitur jaringan gagal di build release |
| HIK-028 | P1 | Confirmed | Leaderboard mengirim dokumen `users` penuh (email, foto base64) ke setiap pembaca | Query `collection('users').orderBy('xp').limit()` lalu `doc.data()` |
| HIK-002 | P1 | Confirmed | Foto profil base64 di dokumen user | Setiap pembaca dokumen user ikut membawa PII + payload besar; batas 1 MiB |
| HIK-035 | P1 | Confirmed | Hapus akun tidak tuntas; kegagalan Auth ditelan | Subkoleksi & akun Auth dapat tertinggal; user diberi tahu sukses palsu |
| HIK-033 | P1 | Confirmed | iOS tanpa deskripsi izin kamera/galeri | Crash saat akses kamera/galeri; kepatuhan App Review |
| HIK-016 | P2 | Unverified | Firestore/Storage rules tidak ada di repo | Tidak bisa dibuktikan siapa boleh baca/tulis; risiko terbesar yang belum terverifikasi |
| HIK-006 | P2 | Confirmed | Reset password membocorkan keberadaan akun | `checkEmailExists` + pesan berbeda |
| HIK-023 | P2 | Confirmed | Validasi email lemah, tanpa verifikasi, error mentah | Email `a@` lolos; error internal diteruskan ke UI |
| HIK-004 | P2 | Confirmed | SHA-256 tanpa salt di dead code | Pola berbahaya bila dipakai ulang; saat ini tidak dieksekusi |
| HIK-003 | P2 | Confirmed | Semua kegagalan tulis Firestore ditelan | Kegagalan rules/offline tidak terlihat; integritas data & audit trail hilang |
| HIK-031 | P2 | Confirmed | Ulasan pengalaman mengklaim sukses palsu | Umpan balik hilang; tidak ada bukti pengiriman |
| HIK-043 | P3 | Confirmed | Subscription `authStateChanges` tidak dibatalkan | Kebocoran listener saat provider di-dispose/recreate |
| HIK-045 | P3 | Confirmed | Tidak ada crash reporting/analytics | Insiden keamanan & error produksi tidak terdeteksi |

Risiko utama yang **tidak bisa dinilai** tanpa akses eksternal: isi `firestore.rules`,
`storage.rules`, konfigurasi API key restrictions, App Check, dan kebijakan retensi data.

## 2. Model Ancaman & Permukaan Serangan

Aplikasi adalah **client-only Flutter** yang berbicara langsung ke Firebase Auth dan Cloud
Firestore (tanpa backend/Cloud Function). Artinya:

1. **Semua aturan keamanan data harus ada di Firestore/Storage rules + Auth.** Kode klien
   bisa dimodifikasi/reverse-engineer; validasi di klien bukan kontrol keamanan.
2. **Tidak ada server-side trust boundary** untuk XP, level, skor, klaim misi, atau hapus akun.
   Client menulis langsung ke `users/{uid}`, subkoleksi, dan (jika rules mengizinkan) bisa
   memanipulasi `xp`, `level`, `quiz_history`, `claimed_missions`, atau `achievements`.
3. **Leaderboard membaca koleksi `users` secara global.** Ini memaksa rules memberi `list`
   pada `users` (atau rules sangat spesifik per-field yang tidak didukung Firestore untuk
   query list), sehingga desain ini bertentangan dengan prinsip least privilege (HIK-028).
4. **Identitas**: Firebase Auth (email/password; metode Google/Apple ada di kode tetapi tidak
   diekspos di UI — HIK-014). Token Auth adalah kredensial utama; tidak ada App Check terlihat
   di kode (tidak ditemukan inisialisasi App Check).

Celah permukaan utama:
- Enumerasi akun lewat reset password (HIK-006).
- Pembacaan lintas pengguna lewat leaderboard (HIK-028) dan dokumen user yang memuat email/foto
  (HIK-002).
- Penghapusan data tidak lengkap (HIK-035).
- Crash iOS saat meminta izin (HIK-033).
- Kegagalan error handling yang menyembunyikan penolakan rules (HIK-003).

## 3. Inventaris Data Pribadi (PII) & Aliran Data

| Lokasi | Data | Sensitivitas | Siapa yang bisa membacanya menurut kode |
|---|---|---|---|
| `users/{uid}.email` | Email | PII | Pemilik; **semua klien** lewat `getTopUsersByXp` (HIK-028) |
| `users/{uid}.photoUrl` | Data URL base64 foto | PII/biometrik-ish | Pemilik; **semua klien** lewat leaderboard (HIK-002, HIK-028); juga dikirim ke Firebase Auth `updatePhotoURL` |
| `users/{uid}.name`, `avatar` | Nama, emoji avatar | PII ringan | Pemilik; semua klien leaderboard (nama disimpan `name`, dibaca `nama` — HIK-027) |
| `users/{uid}` field progres/XP/level/streak/script guide | Aktivitas belajar | Sedang | Pemilik; seluruh field ikut terkirim ke pembaca leaderboard (HIK-028) |
| `users/{uid}/quiz_history/*` | Skor, total, tipe, waktu | Sedang | Pemilik (rules unknown) |
| `users/{uid}/learned_characters/*` | Karakter dipelajari | Rendah | Pemilik |
| `users/{uid}/claimed_missions/*` | Klaim misi + XP | Rendah | Pemilik |
| `users/{uid}/srs_stats/*` | Statistik SRS | Rendah | Pemilik |
| `users/{uid}/achievements/*` | Badge | Rendah | Pemilik |
| SharedPreferences perangkat | Sesi/preferensi/onboarding, review lokal | Rendah–sedang | Lokal perangkat (tidak dienkripsi khusus) |
| `android/app/google-services.json` | Project config klien | Konfigurasi publik | Ter-track di git (normal untuk config klien; bukan server secret) |

Catatan:
- `photoUrl` base64 dibaca dari file lalu `updatePhotoURL` Firebase Auth (`provider_profil.dart:226-244`);
  Firebase Auth tidak dirancang menyimpan data URL besar (HIK-002).
- Setelah logout, `ProfileProvider.clear()` tidak mereset `photoUrl` dan
  `unlockedAchievements` (HIK-008), sehingga sisa data tampilan akun sebelumnya bisa terlihat
  di sesi berikutnya.
- `prefs.clear()` saat logout menghapus preferensi perangkat (bahasa/tema/onboarding); ini isu
  privasi perangkat bersama vs kenyamanan, dibahas di `04-BUGS.md` (tanpa ID terpisah).

## 4. Analisis Temuan Kunci

### 4.1 HIK-028 — Leaderboard mengekspos seluruh dokumen pengguna (P1)
**Bukti:** `firebase_data_service.dart:82-94`:
```dart
final querySnapshot = await _firestore
    .collection('users')
    .orderBy('xp', descending: true)
    .limit(limit)
    .get();
return querySnapshot.docs.map((doc) => doc.data()).toList();
```
`layar_papan_peringkat.dart:112-121` hanya butuh `name`, `xp`, `level`, `avatar`, tetapi
menerima seluruh map (email, photoUrl base64, dll). `users/{uid}` dibuat di
`firebase_auth_service.dart:20-51` dengan `email` dan `photoUrl`.

**Dampak:** setiap pengguna yang membuka leaderboard (dan siapa pun yang memanggil query
serupa bila rules longgar) dapat membaca email + foto + data progres semua pengguna.
Melanggar prinsip minimalisasi data (UU PDP/GDPR), memperbesar payload (base64), dan
memaksa rules `users` memberi akses list.

**Rekomendasi:**
- Buat koleksi publik terpisah `leaderboard/{uid}` hanya berisi `name`, `avatar`, `xp`,
  `level`, `updated_at` (idealnya ditulis oleh Cloud Function/trigger dari perubahan `users`).
- `users/{uid}` hanya boleh dibaca/ditulis pemilik; tolak `list` pada `users`.
- Alternatif sementara: query dengan proyeksi field jika SDK mendukung dan rules membatasi
  field, tetapi Firestore rules tidak memfilter per-field untuk list query — jadi proyeksi
  koleksi terpisah tetap diperlukan.
- Backfill data leaderboard dari `users`, lalu ubah `getTopUsersByXp` membaca koleksi baru.

**Test emulator:** user A tidak bisa `get`/`list` `users/{B}`; bisa `get`/`list`
`leaderboard/{B}`; payload tidak memuat email/photoUrl/streak.

### 4.2 HIK-002 — Foto profil base64 di dokumen user (P1)
**Bukti:** `firebase_data_service.dart:50-66` membaca file → `base64Encode` → `update({'photoUrl': 'data:image/jpeg;base64,...'})`.
`hero_profil.dart:22-66` memilih gambar kamera/galeri (maxWidth/maxHeight 200, quality 50),
tetapi base64 masih membengkak dan disimpan di dokumen utama.

**Dampak:** dokumen Firestore dibatasi 1 MiB (termasuk seluruh field lain); bila terlampaui,
write gagal dan error ditelan (HIK-003). Setiap pembacaan `users` (profil, misi, progres,
leaderboard) membawa string base64; `firebase_storage` sudah ada di `pubspec.yaml` tetapi
tidak dipakai.

**Rekomendasi:**
- Upload ke Firebase Storage path `users/{uid}/avatar.jpg`, simpan `getDownloadURL()` (URL
  pendek) di `photoUrl`; hapus `updatePhotoURL` dengan data URL besar.
- Bersihkan `photoUrl` base64 lama (migrasi: upload lalu replace, atau set null).
- Siapkan Storage rules: hanya pemilik yang write, ukuran/tipe dibatasi, read sesuai
  kebutuhan (URL download publik atau via token).
- Jika fitur foto tidak diprioritaskan, opsi termurah: hapus unggah foto dan dependency.

### 4.3 HIK-035 — Penghapusan akun tidak tuntas (P1)
**Bukti:** `layar_profil.dart:521-557` dan `firebase_data_service.dart:68-76` (hanya
`users/{uid}.delete()`). Subkoleksi tidak disapu; kegagalan `currentUser.delete()` ditelan
`catch (_)` lalu fallback `logout()`; pengguna tetap dinavigasi ke login seolah sukses.

**Dampak:** kewajiban "right to erasure" tidak terpenuhi; data riwayat belajar, klaim misi,
SRS, dan achievement tetap ada di bawah UID yang (bila Auth masih hidup) masih bisa login
kembali.

**Rekomendasi:**
- Re-autentikasi (email/password atau provider) sebelum menghapus.
- Hapus subkoleksi secara rekursif (Cloud Function callable lebih aman & atomik; atau batched
  writes berulang di client dengan batas 500 write/batch).
- Hapus objek Storage `users/{uid}/*` bila ada.
- Baru panggil `currentUser.delete()`; tangani error `requires-recent-login` dengan dialog
  re-auth; jangan logout sebagai "sukses".
- Tambahkan audit log penghapusan (tanpa PII) dan test emulator.

### 4.4 HIK-016 — Tidak ada security rules di repo (P2, Unverified)
**Bukti:** `firebase.json` hanya berisi konfigurasi `flutter`; tidak ada `firestore.rules`,
`storage.rules`, `.firebaserc`, atau folder `firebase/`; `firebase.json` tidak punya blok
`firestore`/`storage`. Tidak dapat diverifikasi dari repo apakah rules default (deny) atau
longgar (allow read/write if true).

**Risiko:** bila rules mengizinkan list/read/write ke `users`, penyerang dapat:
- membaca seluruh data pribadi & progres semua pengguna;
- mengubah `xp`/`level` sembarang (memalsukan leaderboard);
- menulis `quiz_history`/`claimed_missions` palsu;
- menghapus data pengguna lain (bergantung aturan tulis).

**Rekomendasi:** jadikan rules sebagai source of truth di repo, deploy via Firebase CLI/CI,
dan tambahkan rules unit test emulator. Contoh target (belum diterapkan):

```js
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isOwner(uid) { return request.auth != null && request.auth.uid == uid; }

    match /users/{uid} {
      allow get: if isOwner(uid);
      allow list: if false;                 // paksa leaderboard lewat koleksi publik
      allow create: if isOwner(uid)
        && request.resource.data.keys().hasAll(['name','email','xp','level'])
        && request.resource.data.xp == 0
        && request.resource.data.level == 1;
      allow update: if isOwner(uid)
        && request.resource.data.diff(resource.data).affectedKeys()
             .hasOnly(['name','avatar','photoUrl','lastActive','updated_at',
                       'hiragana_percent','katakana_percent','hiragana_level',
                       'katakana_level','script_guide_level','last_study_date',
                       'current_streak','best_streak']);
      allow delete: if false;               // hapus lewat callable setelah re-auth
    }

    match /leaderboard/{uid} {
      allow read: if request.auth != null;
      allow write: if false;                // ditulis trigger/admin
    }

    match /users/{uid}/{subcol}/{docId} {
      allow read, write: if isOwner(uid);
      // Batasi tipe data & nilai bila ditulis langsung dari klien.
    }
  }
}
```
Catatan: `xp`/`level` sengaja tidak boleh di-update klien pada contoh di atas; pindahkan
`addXp`, `claimMission`, dan unlock ke Cloud Function/transaction server-side agar tidak bisa
dimanipulasi dan sekaligus menyelesaikan HIK-010.

### 4.5 Auth: enumerasi, validasi, error (HIK-006, HIK-023)
- **HIK-006:** hapus `checkEmailExists` dari alur reset; selalu pakai respons generik.
- **HIK-023:** validasi email proper; kirim verifikasi email; map error Auth ke pesan i18n,
  jangan tampilkan `e.toString()`; pertimbangkan App Check + rate limit di Firebase Auth
  (fitur backend; verifikasi di console).
- **HIK-014:** kode Google/Apple tidak diekspos; jika diaktifkan, siapkan entitlement iOS &
  konfigurasi OAuth; jika tidak, hapus dependency agar permukaan serangan berkurang.
- **HIK-043:** simpan `StreamSubscription` dan `cancel()` di `dispose()`.

### 4.6 Integritas klien & error handling (HIK-003, HIK-004)
- **HIK-003:** error ditelan di semua method `FirebaseDataService`. Untuk keamanan, ini
  berarti penolakan rules atau kegagalan tulis tidak terlihat; juga tidak ada audit/error
  telemetry. Perbaiki propagasi error (Result/typed exception) sebelum mengetatkan rules,
  agar UI menampilkan kegagalan.
- **HIK-004:** `database_helper.dart:18` `sha256.convert(bytes)` tanpa salt (dan tanpa
  iterasi) — saat ini dead code (tidak diimpor file lain), tetapi hapus agar tidak dipakai
  ulang. Password production ditangani Firebase Auth; jangan menyimpan hash password lokal.

## 5. Konfigurasi Platform & Secret

- **Android INTERNET (HIK-026):** bukan celah serangan, tetapi blocker release. Manifest
  `main` tanpa `INTERNET`; hanya debug/profile. Perbaiki di manifest `main` dan verifikasi
  merged manifest release.
- **iOS Info.plist (HIK-033):** wajib `NSCameraUsageDescription` dan
  `NSPhotoLibraryUsageDescription` sebelum `image_picker` dipakai; tanpa itu iOS menghentikan
  app. Tambahkan juga `NSPhotoLibraryAddUsageDescription` bila menyimpan gambar. Teks harus
  spesifik agar lolos App Review.
- **Secret & file konfigurasi:**
  - `android/app/google-services.json` ter-track di git. Ini config klien (bukan server
    secret), tetapi memuat project ID/API key klien; terapkan API key restrictions di Google
    Cloud Console (Android package/SHA-1, Firebase API).
  - `android/key.properties` dan `android/app/release-key.jks` ada di working tree lokal dan
    di-ignore oleh `android/.gitignore`; tidak ter-track. Jangan pernah commit.
  - Tidak ditemukan server key/`.env` di file yang ditinjau; audit tidak membuka file secret.
  - Tidak ada `firebase_options.dart` untuk web/macOS (melempar error pada platform itu,
    baris 19-33); tidak relevan untuk target Android/iOS saat ini.
- **App Check:** tidak ditemukan inisialisasi App Check di kode; pertimbangkan Firebase App
  Check untuk membatasi abuse API dari klien tidak resmi.

## 6. Rekomendasi Rules Storage (jika foto pindah ke Storage)

```js
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /users/{uid}/{file} {
      allow read: if request.auth != null; // atau public read jika perlu
      allow write: if request.auth != null
        && request.auth.uid == uid
        && request.resource.size < 2 * 1024 * 1024
        && request.resource.contentType.matches('image/.*');
    }
  }
}
```

## 7. Matriks Uji Keamanan yang Disarankan (Emulator)

| Skenario | Ekspektasi |
|---|---|
| User A `get` `users/{B}` | DENIED |
| User A `list` `users` | DENIED |
| User A mengubah `users/{B}.xp` | DENIED |
| User A mengubah `users/{A}.xp` langsung | DENIED (XP lewat callable) |
| User A menulis `quiz_history` palsu miliknya | mengikuti aturan validasi skema/nilai |
| User A membaca `leaderboard` | ALLOWED; payload hanya field publik |
| User A menulis `leaderboard/{B}` | DENIED |
| Tanpa login membaca `users/{A}` | DENIED |
| Upload avatar >2 MB / bukan image | DENIED |
| User A menghapus akun via callable tanpa re-auth | DENIED / minta re-auth |

## 8. Checklist Hardening Sebelum Rilis

- [ ] HIK-028: pindahkan data publik leaderboard ke koleksi terpisah; batasi `users` hanya pemilik.
- [ ] HIK-002: foto ke Storage + rules; hapus base64 dari `users`.
- [ ] HIK-035: re-auth + recursive delete subkoleksi/Storage + hapus Auth; error tidak ditelan.
- [ ] HIK-016: commit `firestore.rules` & `storage.rules`, deploy lewat CI, jalankan rules test.
- [ ] Pindahkan XP/level/klaim misi ke Cloud Function/transaction tervalidasi (menutup HIK-010 & manipulasi XP).
- [ ] HIK-006/HIK-023: pesan reset generik, validasi email, verifikasi email, error i18n.
- [ ] HIK-003: propagasi error + log (HIK-045) sebelum/bersamaan dengan pengetatan rules.
- [ ] HIK-026/HIK-033: manifest Android & Info.plist iOS lengkap; uji build release & device.
- [ ] Aktifkan App Check dan API key restrictions.
- [ ] Hapus dead code `DatabaseHelper` (HIK-004) & dependency tak terpakai (HIK-014).
- [ ] Terapkan prinsip minimalisasi data: jangan simpan data yang tidak perlu; tetapkan retensi.
