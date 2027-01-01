# 06 — Database & Kontrak API

Sumber data aktif aplikasi adalah **Cloud Firestore** melalui `FirebaseDataService` dan
`FirebaseAuthService`. Layer **SQLite (`DatabaseHelper`) mati** — tidak diimpor file lain
(HIK-004). Dokumen ini memetakan skema nyata dari kode, ketidakkonsistenan kontrak, query,
integritas, dan rekomendasi perbaikan. Karena security rules tidak ada di repo (HIK-016),
izin akses aktual tidak dapat diverifikasi.

## 1. Struktur Koleksi

```text
Firestore
└── users/{uid}
    ├── quiz_history/{autoId}
    ├── learned_characters/{character}
    ├── claimed_missions/{date}_{missionType}
    ├── srs_stats/{character}
    └── achievements/{achievementId}
```

Tidak ada koleksi publik terpisah untuk leaderboard — leaderboard membaca `users` langsung
(HIK-028).

## 2. Skema Dokumen

### 2.1 `users/{uid}`

Field yang teridentifikasi dari penulis/pembaca:

| Field | Tipe | Ditulis oleh | Dibaca oleh | Catatan |
|---|---|---|---|---|
| `uid` | string | `UserModelFirebase.toJson()` (`firebase_auth_service.dart:25-35`) | `getUserData` | Duplikat dari `doc.id` |
| `name` | string | auth service (`:20-51`), `updateName` (`firebase_data_service.dart:40-48`) | `provider_profil.dart:87` | **Leaderboard membaca `nama`** (HIK-027) |
| `email` | string | auth service | `provider_profil.dart:95` | PII; ikut terekspos di leaderboard (HIK-028) |
| `photoUrl` | string? | auth service (dari `user.photoURL`), `uploadProfilePicture` (`:50-66`) | `provider_profil.dart:83` | Base64 data URL setelah upload (HIK-002) |
| `avatar` | string | `updateAvatar` (`:30-38`) | `provider_profil.dart:82`, leaderboard | Emoji/string |
| `totalScore` | int | auth service (0) | tidak ditemukan | **Dead field**; digantikan `xp` (lihat `user_model_firebase.g.dart:15,27`) |
| `unlockedLevel` | int | auth service (1) | tidak ditemukan | **Dead field**; digantikan `hiragana_level`/`katakana_level` |
| `createdAt` | Timestamp | auth service (`DateTime.now()`) | `provider_profil.dart:97-116` | camelCase |
| `lastActive` | Timestamp? | auth service (`:38`) | tidak ditemukan | Diperbarui tiap login |
| `xp` | int | `addXp` (`:96-122`, transaksi) | `provider_profil.dart:133`, leaderboard | **Tidak dibuat saat register** → dokumen baru tanpa `xp` (HIK-027) |
| `level` | int | `addXp` | `provider_profil.dart:134`, leaderboard | Formula `while (newXp >= newLevel * 100)` (HIK-025) |
| `hiragana_percent` | double | `updateProgress` (`:124-142`) | `provider_profil.dart:130`, `layanan_progres.dart:34` | 0..1 |
| `katakana_percent` | double | `updateProgress` | `:131`, `:35` | 0..1 |
| `hiragana_level` | int | `updateProgress` | `layanan_progres.dart:29,52` | Level unlocked |
| `katakana_level` | int | `updateProgress` | `layanan_progres.dart:30,55` | Level unlocked |
| `script_guide_level` | int | `updateScriptGuideLevel` (`:144-153`) | `provider_profil.dart:132` | 1-based |
| `last_study_date` | string `yyyy-MM-dd` | `updateStreak` (`:256-270`) | `layanan_progres.dart:105` | Kosong `''` saat reset |
| `current_streak` | int | `updateStreak` | `provider_profil.dart:121` | |
| `best_streak` | int | `updateStreak` | `provider_profil.dart:122` | |
| `updated_at` | Timestamp | `addXp`, `updateProgress`, `updateScriptGuideLevel` | tidak ditemukan | snake_case, beda gaya dengan `createdAt`/`lastActive` |

**Kontrak tidak konsisten:** satu dokumen mencampur field camelCase dari model
(`createdAt`, `lastActive`) dan snake_case dari service (`updated_at`, `hiragana_level`);
`totalScore`/`unlockedLevel` tidak pernah diupdate; `xp`/`level` tidak dibuat saat registrasi;
leaderboard membaca `doc.data()` tanpa `doc.id` (`getTopUsersByXp:84-89`) sehingga
`user['id']` selalu null.

### 2.2 `users/{uid}/quiz_history/{autoId}`

| Field | Tipe | Penulis | Pembaca |
|---|---|---|---|
| `quiz_type` | string (`hiragana`/`katakana`/`mixed`) | `insertQuizHistory` (`firebase_data_service.dart:159-179`) | `getQuizStats` (`:198-203`) |
| `score` | int | idem | idem |
| `total` | int | idem | **Tidak dipakai** untuk high score (HIK-036) |
| `created_at` | Timestamp (server) | idem | `getQuizHistory` (`:231-239`) |

Semua dokumen dibaca penuh oleh `getQuizStats` (`:181-223`) dan `getQuizHistory` (`:225-246`);
`getQuizHistory` tanpa limit dan memutasi map untuk mengubah Timestamp → ISO string.

### 2.3 `users/{uid}/learned_characters/{character}`

| Field | Tipe | Penulis | Catatan |
|---|---|---|---|
| `character` | string | `markCharacterAsLearned` (`:277-299`) | Doc id = karakter |
| `created_at` | Timestamp (server) | idem | |
| `created_at_str` | string ISO lokal (`DateTime.now().toIso8601String()`) | idem | Query `hasLearnedCharacterOn` (`:332-346`) memakai batas `'$dateStr-00:00:00'`..`'-23:59:59'` → **tidak pernah cocok** (HIK-001) |

Ditulis hanya jika dokumen `character` belum ada (`:286-293`); `markCharacterAsLearned`
mengembalikan 1 (baru), -1 (sudah ada), 0 (error). `getLearnedCharacters` membaca seluruh
subkoleksi.

### 2.4 `users/{uid}/claimed_missions/{date}_{missionType}`

| Field | Tipe | Penulis | Catatan |
|---|---|---|---|
| `date` | string `yyyy-MM-dd` | `claimMission` (`:352-384`) | Query by `date` (`:386-401`) |
| `mission_type` | string | idem | `lesson`/`streak`/`quiz`? lihat `provider_misi.dart` |
| `xp_reward` | int | idem | Disimpan dari argumen klien; dijumlahkan oleh `getTotalMissionXP` (`:403-419`) |
| `created_at` | Timestamp (server) | idem | |

Doc id deterministik `${date}_$missionType`; alur klaim + `addXp` tidak atomik (HIK-010).

### 2.5 `users/{uid}/srs_stats/{character}`

| Field | Tipe | Catatan |
|---|---|---|
| `character` | string | Doc id = karakter |
| `correct_count` | int | ditambah tiap jawaban benar |
| `wrong_count` | int | ditambah tiap jawaban salah |
| `last_reviewed` | Timestamp (server) | Diperbarui tiap jawaban via transaksi |

Ditulis per jawaban kuis (`layar_kuis.dart:143`) namun `getSrsStats` tidak pernah dipanggil
layar (HIK-042).

### 2.6 `users/{uid}/achievements/{achievementId}`

| Field | Tipe | Catatan |
|---|---|---|
| `id` | string | Sama dengan doc id |
| `unlocked_at` | Timestamp (server) | |

Doc id contoh: `badge_pemula`, `badge_pelajar`, `badge_terampil`, `badge_ahli`,
`badge_master` (`provider_profil.dart:147-153`).

## 3. Query & Kebutuhan Indeks

| Query | Lokasi | Limit | Indeks dibutuhkan | Status |
|---|---|---|---|---|
| `users` `.orderBy('xp', desc).limit(50)` | `getTopUsersByXp:82-89` | 50 | single-field `xp` (otomatis) | Menolak dokumen tanpa `xp`; butuh izin list `users` (HIK-016/028) |
| `users` `.where('email', ==).limit(1)` | `checkEmailExists:148-160` | 1 | single-field `email` | Dipakai untuk enumeration (HIK-006) |
| `users/{uid}/quiz_history.get()` | `getQuizStats:181-223` | **tidak ada** | — | Overfetch (HIK-012) |
| `quiz_history.orderBy('created_at', desc).get()` | `getQuizHistory:225-246` | **tidak ada** | single-field `created_at` | Overfetch + mutasi map (HIK-012) |
| `learned_characters.get()` | `getLearnedCharacters:301-315` | tidak | — | Wajar (maks 184) tetapi dipanggil berulang |
| `learned_characters.where('created_at_str', >=, <=)` | `hasLearnedCharacterOn:332-346` | tidak | single-field `created_at_str` | Rentang tidak valid (HIK-001) |
| `claimed_missions.where('date', ==)` | `getClaimedMissions:386-401` | tidak | single-field `date` | |
| `claimed_missions.get()` | `getTotalMissionXP:403-419` | **tidak ada** | — | Tumbuh tiap hari; dijumlahkan di klien (HIK-011/012) |
| `srs_stats.get()` | `getSrsStats:464-476` | tidak | — | Tidak dipanggil (HIK-042) |
| `achievements.get()` | `getUnlockedAchievements:501-513` | tidak | — | |

Tidak ada file indeks di repo (`firestore.indexes.json` tidak ditemukan). Semua query di atas
hanya butuh single-field index otomatis; jika nanti agregasi/paginasi menambah filter+sort
kombinasi, indeks komposit harus didefinisikan dan di-deploy.

## 4. Katalog Method Layanan

### 4.1 `FirebaseDataService` (`lib/layanan/firebase_data_service.dart`)
Semua method menelan error (`debugPrint`, return default) — HIK-003.

| Method | Baris | Return | Error ditelan |
|---|---|---|---|
| `getUser(uid)` | 18-28 | `Map?` | ya → null |
| `updateAvatar(uid, avatarUrl)` | 30-38 | `void` | ya |
| `updateName(uid, newName)` | 40-48 | `void` | ya |
| `uploadProfilePicture(uid, file)` | 50-66 | `String?` (data URL) | ya → null |
| `deleteUser(uid)` | 68-76 | `bool` | ya → false (hanya doc user; subkoleksi tidak dihapus HIK-035) |
| `getProgress(uid)` | 78-80 | `Map?` | alias `getUser` |
| `getTopUsersByXp({limit=50})` | 82-94 | `List<Map>` | ya → []; **tanpa uid/doc.id** |
| `addXp(uid, xpToAdd)` | 96-122 | `void` | ya; transaksi baca-lalu-update `xp`/`level` |
| `updateProgress(...)` | 124-142 | `void` | ya |
| `updateScriptGuideLevel(uid, level)` | 144-153 | `void` | ya |
| `insertQuizHistory(...)` | 159-179 | `void` | ya |
| `getQuizStats(uid)` | 181-223 | `Map<String,int>` | ya → nol; scan penuh |
| `getQuizHistory(uid)` | 225-246 | `List<Map>` | ya → []; tanpa limit; mutasi map |
| `getStreak(uid)` | 252-254 | `Map?` | alias `getUser` |
| `updateStreak(...)` | 256-270 | `void` | ya |
| `markCharacterAsLearned(uid, char)` | 277-299 | `int` | ya → 0 |
| `getLearnedCharacters(uid)` | 301-315 | `List<String>` | ya → [] |
| `isCharacterLearned(uid, char)` | 317-330 | `bool` | ya → false |
| `hasLearnedCharacterOn(uid, dateStr)` | 332-346 | `bool` | ya → false; query selalu kosong (HIK-001) |
| `claimMission(uid, date, type, xp)` | 352-384 | `int` (1/-1) | ya → -1; non-atomik (HIK-010) |
| `getClaimedMissions(uid, date)` | 386-401 | `List<String>` | ya → [] |
| `getTotalMissionXP(uid)` | 403-419 | `int` | ya → 0; scan penuh |
| `updateSrsStat(...)` | 425-462 | `void` | ya; transaksi per jawaban |
| `getSrsStats(uid)` | 464-476 | `List<Map>` | ya → []; tidak dipanggil UI |
| `unlockAchievement(uid, id)` | 481-499 | `void` | ya |
| `getUnlockedAchievements(uid)` | 501-513 | `List<String>` | ya → [] |

### 4.2 `FirebaseAuthService` (`lib/layanan/firebase_auth_service.dart`)

| Method | Baris | Catatan |
|---|---|---|
| `_createOrUpdateFirestoreUser` | 20-50 | Buat dokumen user via `UserModelFirebase.toJson()` atau update `lastActive`/`name` |
| `registerWithEmail` | 53-67 | createUser + updateDisplayName + Firestore doc |
| `loginWithEmail` | 70-83 | signIn + update doc |
| `signInWithGoogle` | 86-105 | **Tidak dipanggil UI** (HIK-014) |
| `signInWithApple` | 108-134 | **Tidak dipanggil UI**; butuh entitlement iOS (HIK-033/014) |
| `getUserData` | 136-146 | Baca doc → `UserModelFirebase.fromJson` |
| `checkEmailExists` | 148-160 | Query `users` by email → enumeration (HIK-006) |
| `sendPasswordResetEmail` | 162-168 | Kirim email reset |
| `signOut` | 170-173 | Google signOut + Auth signOut |
| `_handleAuthException` | 175+ | Map kode error Auth → teks i18n (sebagian) |

## 5. Integritas Data & Masalah Kontrak

| Masalah | ID | Ringkas |
|---|---|---|
| Field leaderboard mismatch | HIK-027 | `nama` vs `name`; `doc.data()` tanpa `id`; user baru tanpa `xp` tidak muncul di `orderBy('xp')`; highlight gagal |
| Data pribadi terekspos | HIK-028 | Dokumen penuh dibaca semua klien (email, photoUrl) |
| Foto base64 di dokumen | HIK-002 | Batas 1 MiB, payload tiap read |
| Tanggal learned tidak ter-query | HIK-001 | `created_at_str` ISO vs batas `-23:59:59` |
| Klaim misi non-atomik | HIK-010 | `set` klaim lalu `addXp` terpisah |
| Baca progres menulis DB | HIK-011 | `getAndUpdateStreak` tanpa `forceActivity` melakukan `updateStreak` |
| Overfetch stats/history | HIK-012 | `.get()` tanpa limit |
| Rekor skor mentah | HIK-036 | `score > high` tanpa `total` |
| Learned semu | HIK-034 | Tap kartu menulis learned + XP |
| Hapus akun tidak rekursif | HIK-035 | Subkoleksi tidak dihapus |
| Error tulis ditelan | HIK-003 | `debugPrint`; kontrak sukses palsu |
| SRS write-only | HIK-042 | Transaksi per jawaban tanpa pembaca |
| Field mati | — | `totalScore`, `unlockedLevel` tidak dibaca/diupdate; `createdAt`/`updatedAt` gaya beda |
| SQLite mati | HIK-004 | Skema paralel tidak dipakai; SHA-256 tanpa salt; formula level beda (HIK-025) |

## 6. Skema Target (Rekomendasi)

```text
users/{uid}                          # privat (pemilik saja)
  name, email, photoUrl (URL https), avatar, xp, level,
  hiragana_percent, katakana_percent, hiragana_level, katakana_level,
  script_guide_level, last_study_date, current_streak, best_streak,
  createdAt, updated_at, stats: { total_quizzes, high_*_pct }  # atau subdoc stats/summary

leaderboard/{uid}                    # publik, ditulis server/trigger
  name, avatar, xp, level, updated_at

users/{uid}/quiz_history/{autoId}
  quiz_type, score, total, created_at        # limit(20) + mulai halaman (startAfter)

users/{uid}/learned_characters/{character}
  character, created_at, learned_date ('yyyy-MM-dd', waktu lokal)

users/{uid}/claimed_missions/{date}_{type}
  date, mission_type, xp_reward, created_at  # klaim + XP dalam 1 transaksi/callable

users/{uid}/achievements/{id}  { id, unlocked_at }
users/{uid}/srs_stats/{char}   # hanya jika fitur SRS diimplementasikan
```

**Migrasi:**
1. Backfill `xp: 0`, `level: 1`, `current_streak: 0`, `best_streak: 0`,
   `last_study_date: ''`, persen/level = 0/1 untuk dokumen lama; perbaiki `name` untuk
   dokumen yang hanya punya `nama`.
2. Backfill `created_date`/`learned_date` dari `created_at_str` agar query harian benar.
3. Buat/populate `leaderboard/{uid}` (trigger atau batch job) sebelum mengubah query client.
4. Bersihkan `photoUrl` base64 setelah migrasi ke Storage.
5. Hapus field `totalScore`/`unlockedLevel` setelah tidak ada pembaca.
6. Tambahkan rules least-privilege + emulator test (lihat `05-SECURITY.md`).

## 7. Dampak ke Dokumen Lain
- Keamanan rules & PII: `05-SECURITY.md`.
- Read/write amplification & biaya: `08-PERFORMANCE.md`.
- Prioritas migrasi: `12-REMEDIATION-ROADMAP.md` (Gelombang 0–2).
