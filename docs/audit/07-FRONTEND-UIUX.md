# 07 — Frontend, UI/UX & Aksesibilitas

Analisis tampilan dilakukan dari **kode** (layar, widget, `tema_aplikasi.dart`, i18n) dan
**11 screenshot** di `test/_screenshots/01..11.png` (lebar 780 px = 390 logical @2x).
Screenshot dihasilkan oleh harness tes dengan Firebase tiruan (`test/_screenshot_support/fake_firebase.dart`)
sehingga **bukan data produksi** dan **hanya mode terang**. Mode gelap, lebar 320/360/430,
text scale, dan device fisik **belum diverifikasi visual**. `prompt.md` di root hanya
referensi target UX (skor 1–10, lebar 390/320/360/430, tombol min 44 px, huruf min 13 px),
bukan instruksi audit.

## 1. Inventaris Layar & Navigasi

- **Bottom navigation 4 tab** (`lib/layar/tata_utama.dart:66-89`): Beranda, Kamus
  (`navDictionary`), Progres (`navProgress`), Profil (`navProfile`). Label memakai `fontSize: 11`
  (`tata_utama.dart:136`).
- **Layar sekunder:** Panduan Aksara, Tabel Pengenalan Huruf, Hiragana, Katakana,
  Latihan Menulis, Kuis (hiragana/katakana/mixed), Kuis Kosakata, Hasil Kuis, Tentang
  Aplikasi, Pengalaman (ulasan), Reset Sandi, Masuk, Daftar, Splash.
- **Alur belajar:** Beranda → Hiragana/Katakana (level + grup) → tap kartu (TTS + detail) →
  kuis grup/level → Hasil Kuis → unlock level berikutnya (HIK-029).

## 2. Observasi Visual per Screenshot (mode terang, data palsu)

| File | Layar | Yang terlihat | Catatan / kaitan |
|---|---|---|---|
| `01_beranda.png` | Beranda | Header hijau gradient, sapaan "Konbanwa / Selamat Malam", nama "Ayu Lestari", pill statistik `7 Hari`, `1250 XP`, `Peringkat`; kartu "Latihan Cepat — 36 huruf siap diuji" dengan tile kana; bagian "Misi Hari Ini" horizontal; kartu kedua misi terpotong di tepi kanan; seksi "Pengertian Huruf Jepang"; grid Hiragana `26%` dan Katakana terkunci; bottom nav | Kartu misi horizontal mengisyaratkan scroll tetapi potongan di tepi kanan terlihat seperti overflow; label nav 11 px (HIK-021). Misi lesson sebenarnya tidak pernah selesai (HIK-001) — data palsu menyembunyikannya |
| `02_kamus.png` | Kamus | Search bar atas; chip kategori (Sapa'an, Kata Ganti, Keluarga, Makanan, Hewan, Waktu, Tempat, Warna, Angka); grid 2 kolom kartu kosakata dengan ikon speaker; kolom kanan tampak terpotong di tepi | Grid 2 kolom perlu dicek di lebar 320/360 (HIK-021); tooltip `'Dengarkan'` hardcode (HIK-032/HIK-018); pencarian naif (HIK-032) |
| `03_progres.png` | Progres | `SliverAppBar` "Progres Belajar" (`layar_progres.dart:278-282`); `KartuStreakProgres`; `KartuProgresPersen` Hiragana & Katakana; kartu statistik total level terbuka & total kuis selesai (`:381`); seksi "Pengingat Belajar" dengan `KartuPengingatBelajar` | Font kecil di kartu streak/persen (HIK-021); `getProgress` melakukan write saat read (HIK-011) |
| `04_profil.png` | Profil | Header hijau, avatar lingkaran + badge kamera, toggle "Mode Terang/Gelap"; menu Bahasa, Atur Ulang Sandi, Beri Masukan, Tentang Aplikasi; seksi Hapus Akun dan tombol KELUAR besar | Kamera memanggil `ImagePicker` tanpa izin iOS (HIK-033); toggle tema tidak menjamin seluruh layar ikut gelap (HIK-024); hapus akun tidak tuntas (HIK-035); logout `prefs.clear()` ikut menghapus bahasa/tema/onboarding |
| `05_hiragana.png` | Hiragana | Header judul, badge `+10 XP`, TabBar level, konten grup karakter, view terkunci untuk level belum terbuka | Badge `+10 XP` padahal aktual +5 (HIK-030); tab label 11 px (HIK-021); `TabBar` hanya memuat level unlocked di initState (HIK-029) |
| `06_katakana.png` | Katakana | Sama dengan Hiragana untuk set Katakana | Isu sama HIK-030/HIK-029/HIK-021 |
| `07_panduan_aksara.png` | Panduan Aksara | Header hijau + tombol kembali bulat; progress bar; teks "3 dari 8 selesai"; banner putih "Pertahankan Semangat! +5 XP tiap level selesai."; 3 item selesai berlabel "+20 XP"; 5 item terkunci | Banner memakai warna putih hardcode → rusak di mode gelap (HIK-038); copy banner `+5 XP` bertentangan dengan kartu `+20 XP` dan kode `addXp(20)` (HIK-038, terkait HIK-030); tombol back 38×38 (HIK-021) |
| `08_tabel_huruf.png` | Tabel Pengenalan | Tab Hiragana/Katakana, tampilan tabel karakter, tombol back `GestureDetector` | Font 11 px pada label (`layar_tabel_pengenalan.dart:150`); `GestureDetector` tanpa Material/ink (HIK-021) |
| `09_papan_peringkat.png` | Papan Peringkat | Daftar #1–#10 dengan ikon trophy/peringkat, nama terpotong ellipsis ("Rina Kusu..."), pill XP; baris pengguna aktif (Aya Lestari) disorot border hijau | Di produksi highlight gagal dan nama kosong karena mismatch `nama`/`id` (HIK-027); payload dokumen penuh membawa email + foto base64 (HIK-028) |
| `10_kuis.png` | Kuis | Header judul kuis + `LinearProgressIndicator`; prompt mendengar; karakter besar (`fontSize: 70`); `IconButton` audio; opsi jawaban; feedback benar/salah; tombol Jawab/Lanjut/Lihat Hasil; dialog keluar | Label "Dengarkan audio" 11 px (HIK-021); audio kana lewat TTS (HIK-015); `updateSrsStat` per jawaban (HIK-042); kuis bisa <4 opsi (HIK-007) |
| `11_hasil_kuis.png` | Hasil Kuis | Header hijau, emoji 👍, skor `7/10` "Bagus!", `+20 XP didapat!`, `7 Streak`, kartu statistik, tombol "Coba Lagi", "Quiz Lain", "Kembali ke Beranda" | Unggahan data dapat gagal senyap (HIK-003); unlock level tidak tercermin tanpa reload (HIK-029) |

**Kualitas visual umum (terang):** palet hijau–putih konsisten, kartu rounded, tipografi
Poppins, header gradient hijau, ikon emoji — tampak rapi dan ramah untuk aplikasi belajar.
Masalah utama bukan estetika terang, melainkan **konsistensi tema gelap**, **ukuran
font/sentuh**, **copy reward yang salah**, dan **keterbatasan pengujian lebar/dark**.

## 3. Target UX (`prompt.md`) vs Kondisi

| Kriteria target | Status audit | Bukti/catatan |
|---|---|---|
| Lebar 390/320/360/430 diuji | **Tidak terverifikasi** — screenshot hanya 390 logical @2x | Perlu golden/device matrix; indikasi risiko: grid kamus & misi horizontal terpotong, `reset_sandi.dart:97` `resizeToAvoidBottomInset: false` (HIK-022) |
| Tombol minimum 44 px | **Gagal di beberapa layar** | Tombol back 38×38 (`layar_tentang_aplikasi.dart:30-31`, `layar_panduan_aksara.dart:91-92`); target `GestureDetector` tanpa ukuran minimum (`tombol_lanjut.dart:44`, `tombol_gradient.dart:52`, `pemilih_mode_tema.dart:30`, `layar_hiragana.dart:97`, `layar_katakana.dart:98`, `layar_tabel_pengenalan.dart:185`, `layar_kuis.dart:232`) → HIK-021 |
| Huruf minimum 13 px | **Gagal di banyak tempat** | 11 px: `tata_utama.dart:136`, `layar_hiragana.dart:177,182`, `layar_katakana.dart:175,180`, `layar_tabel_pengenalan.dart:150`, `layar_kuis.dart:336`; 12 px: `layar_hiragana.dart:142`, `layar_katakana.dart:140`, `layar_tentang_aplikasi.dart:137`; 9–12 px lain: `tujuanbelajar.dart:303,314`, `alasan_beranda.dart:233`, `layar_panduan_aksara.dart:196`, `layar_profil.dart:328`, `reset_sandi.dart:285,424`, `layar_pengalaman.dart:465`, `pemilih_mode_tema.dart:59`, `kartu_streak_progres.dart:60,80`, `kartu_progres_persen.dart:74,89` → HIK-021 |
| Dark mode didukung | **Sebagian** | Toggle ada di Profil (`pemilih_mode_tema.dart`); `HiKataColors.dark` lengkap (`tema_aplikasi.dart:60-81`), tetapi `AppThemes.light` tanpa `textTheme` (`:136-146`), `AppThemes.dark` punya (`:160-168`); banyak layar memakai `AppColors`/warna hardcode (`layar_panduan_aksara.dart:30,166-205`, `reset_sandi.dart:68,101,426`, `tema_aplikasi.dart:189-200`) → HIK-024, HIK-022, HIK-038 |
| Tidak ada teks hardcode non-i18n | **Gagal** | `dasbor_belajar.dart:421` 'Progres', `layar_hiragana.dart:139` "+10 XP", `layar_katakana.dart:137` "+10 XP", `layar_kamus.dart:226` 'Dengarkan', `layar_papan_peringkat.dart:197` 'Level $level', `layar_pengalaman.dart:77-90` email/subjek Indonesia, `layanan_notifikasi.dart:119-121,156-157`, `tata_utama.dart` sebagian teks; `layar_tabel_pengenalan.dart:244-245` `'Hiragana'`/`'Katakana'` (nama aksara wajar) → HIK-018 |
| Umpan balik sukses jujur | **Gagal** | Semua error Firestore ditelan (HIK-003); ulasan menampilkan sukses meski email gagal dibuka (HIK-031); klaim misi bisa XP hilang (HIK-010) |
| Konsistensi copy reward | **Gagal** | Header Hiragana/Katakana `+10 XP` vs aktual `+5` (HIK-030); banner panduan `+5 XP` vs item/kode `+20 XP` (HIK-038) |

## 4. Tema & Sistem Desain

- `HiKataColors` (`tema_aplikasi.dart:4-81`) mendefinisikan token terang/gelap (background
  gradient, card, teks, nav, table, progress track, divider, tab indicator). `AppColors`
  (`:176-200`) menyimpan konstanta lama (`primaryGreen` `0xFF2E9E5B`, `secondaryGreen`,
  gradient, card gradient).
- **HIK-024 (P2):** `AppThemes.light` (`:136-146`) tidak mengeset `textTheme` (hanya dark
  yang punya), sehingga tipografi light memakai default Material, bukan Poppins konsisten.
  `AppColors.backgroundGradient` memakai dua warna identik `0xFF2E9E5B` (`:189-194`) → gradien
  no-op; `cardGradient` putih (`:196-200`) bisa menimpa tema gelap. Warna hardcode lain di
  `layar_panduan_aksara.dart:30` (`AppColors.primaryGreen`) dan `reset_sandi.dart:426`
  (`Colors.white`) membuat teks/permukaan tidak terbaca di mode gelap.
- **Rekomendasi:** jadikan `context.hiKata` satu-satunya sumber warna; lengkapi
  `light.textTheme` dan `dark.textTheme` dengan Poppins; hapus `AppColors`/`Colors.white`
  hardcode; tambah golden test light & dark untuk layar utama; siapkan tema tipografi
  (skala 11/12 → minimal 13).

## 5. Temuan UI/UX per Layar

### HIK-018 — String hardcoded (P3, Confirmed)
Sejumlah teks tidak melalui slang/i18n: label "Progres", "+10 XP", tooltip "Dengarkan",
"Level $level", email & subjek ulasan bahasa Indonesia, judul notifikasi, sebagian label
`tata_utama`. Dampak: locale `en` tetap menampilkan Indonesia; copy sulit diubah dan rawan
salah (lihat HIK-030/038). Perbaikan: tambahkan key di `slang.yaml` + regenerate, ganti
semua literal, cek grep `Text('` tersisa.

### HIK-021 — Aksesibilitas & target sentuh (P3, Confirmed)
Ukuran font 9–12 px tersebar (lihat tabel target); tombol back 38×38 dan beberapa aksi
memakai `GestureDetector` tanpa ukuran/umpan balik Material. Dampak: sulit dibaca lansia
atau pengguna di layar kecil, target sentuh di bawah pedoman 44–48 px. Perbaikan: skala
tipografi minimum 13 px (body 14–16), bungkus target dengan `IconButton`/`InkWell` dan
`constraints: BoxConstraints(minWidth: 44, minHeight: 44)`, uji text scale 1.3–2.0 &
golden. Tambahkan `Semantics` untuk tombol ikon (kamera, audio, kembali).

### HIK-022 — Reset sandi (P2, Confirmed)
`reset_sandi.dart:97` `resizeToAvoidBottomInset: false`; `Spacer` di `Column` non-scroll
(`:146,180,197,226`) → keyboard android menutupi field/tombol; warna gradient/putih hardcode
(`:68,101,426`). Perbaikan: hapus `resizeToAvoidBottomInset: false`, gunakan
`SingleChildScrollView` + `LayoutBuilder`/`SafeArea`, token tema; test dengan keyboard
terbuka di 320×568.

### HIK-031 — Layar Pengalaman/Ulasan (P2, Confirmed)
`layar_pengalaman.dart:72-139`: `launchUrl` tidak dicek (`:92-96`), selalu menyimpan
`review_*` ke prefs dan dialog sukses (`:98-101,110-138`); email hardcode Indonesia
(`:77-90`); `review_tag` menyimpan label terjemahan (`:101`) sehingga berubah saat locale
ganti; `_loadLastReview` memakai `context.t` sebelum `await` (`:37-47`); `setState` setelah
`await` tanpa cek `mounted` (`:49-70`). Perbaikan: cek hasil launch, simpan key stabil,
i18n subjek/body, guard `mounted`.

### HIK-032 — Kamus (P2, Confirmed)
`layar_kamus.dart:16` membuat `FlutterTts` sendiri (instansi ketiga setelah
`layanan_audio.dart:12` dan `layanan_pelafalan.dart`), `:26-34` set bahasa/rate, `:37-41`
dispose hanya `stop()`, `:226` tooltip "Dengarkan" hardcode, `:48-55` pencarian
`toLowerCase().contains` sederhana. Perbaikan: pakai `PronunciationService`, i18n tooltip,
normalisasi input (trim/lowercase/macron), debounce, dispose benar. Tambahan UI: ejaan
kategori "Sapa'an" perlu dicek konsistensinya.

### HIK-037 — Latihan Menulis (P2, Confirmed)
`kanvas_gambar.dart:48-52` `shouldRepaint` membandingkan `oldDelegate.strokes != strokes`
padahal list dimutasi in-place di `layar_latihan_menulis.dart:24-35`; `:37-39` `onPanEnd`
kosong; `:307` grid `shouldRepaint` false (warna tidak ikut tema); `:185-203` hanya undo/clear
tanpa validasi/simpan. Perbaikan: salin list/counter revisi, bandingkan `lineColor` grid,
`RepaintBoundary`/`ListenableBuilder`, tambah tombol selesai/evaluasi sederhana.

### HIK-038 — Panduan Aksara (P2, Confirmed)
Header `primaryGreen` hardcode (`:30`), banner putih (`:166-205`), copy banner `+5 XP`
(`:193`) vs item `+20 XP` (`kartu_panduan_aksara.dart:99-110`) dan kode `addXp(20)`
(`provider_profil.dart:210-224`); item ditandai selesai hanya karena sheet ditutup
(`.then`). Perbaikan: token tema, tombol "Tandai selesai" eksplisit, selaraskan copy reward
dengan `XpRules` (HIK-030).

### HIK-029 — Unlock level tidak refresh (P2, Confirmed)
Lihat `04-BUGS.md`; di UI tab level tetap terkunci setelah lulus sampai keluar-masuk layar.

### HIK-030 — Label XP (P3, Confirmed)
Header `layar_hiragana.dart:139`, `layar_katakana.dart:137` "+10 XP" vs `addXp(uid,5)`
(`layanan_progres.dart:188`).

### HIK-027 / HIK-028 — Papan Peringkat (P1, Confirmed)
Mismatch `nama`/`id`/`email` dan user tanpa `xp` → highlight dan nama kosong di produksi
(HIK-027). Payload penuh (email + base64) dikirim ke klien (HIK-028). Di screenshot palsu,
baris "Aya Lestari" tersorot dan nama tampil karena data fake memakai kunci yang cocok.
Terapkan perbaikan keamanan di `05-SECURITY.md` dan selaraskan model.

### HIK-013, HIK-039, HIK-040, HIK-041 — Lain-lain
- **HIK-013:** Splash 4 detik tetap (`layar_splash.dart:49`) vs animasi 1,5 detik
  (`:33-36`).
- **HIK-039:** Tentang Aplikasi: `FutureBuilder(PackageInfo.fromPlatform())` dipanggil di
  `build` (`layar_tentang_aplikasi.dart:265-266`) → panggil di `initState`/cache; tombol
  back 38×38 (`:27-32`), ikon 36×36 (`:238-239`), font 12 px (`:137`).
- **HIK-040:** Nama tampilan Android "HI Kata" vs iOS "Hikata" (`AndroidManifest.xml:10`,
  `Info.plist:9-18`), email ulasan "HI Kata", README `# hikata`.
- **HIK-041:** Pengingat harian `Asia/Jakarta` hardcode, exact alarm, `cancelAll` hanya
  id 101; UI toggle pengingat (`KartuPengingatBelajar`) tidak benar-benar mematikan semua
  notifikasi; reschedule tiap resume.

### Kepercayaan & umpan balik (HIK-003, HIK-005, HIK-008, HIK-034)
- Semua kegagalan tulis tampil seperti sukses (HIK-003): tombol simpan nama, kuis, klaim
  misi, ulasan; UI perlu state error + retry.
- Register sukses langsung diarahkan ke Login (HIK-005) — membingungkan.
- Setelah logout/ganti akun, foto & badge akun lama bisa tampil (HIK-008).
- Tap kartu karakter langsung dianggap learned + XP tanpa konfirmasi (HIK-034) — pengguna
  bisa merasa progresnya palsu.

## 6. Kelemahan Pengujian UI

- Screenshot hanya 1 ukuran (390 logical @2x) & 1 tema (terang), tanpa golden baseline
  otomatis; tidak ada test interaksi UI (tap, scroll, keyboard) pada repo.
- Belum ada pengecekan overflow/`RenderFlex` pada 320/360/430; tidak ada text scale test.
- Harness memakai fake Firebase; perilaku offline/error/lambat tidak terlihat.
- Lihat `09-TESTING.md` untuk rencana perbaikan.

## 7. Rekomendasi Prioritas UI

1. **P1:** Papan peringkat (HIK-027/028) — perbaiki data & privasi; copy/nama (HIK-040)
   menyusul P3.
2. **P2:** Tema & keterbacaan (HIK-024, HIK-022, HIK-038), alur register (HIK-005), fake
   success (HIK-003), ulasan (HIK-031), kamus/TTS (HIK-032, HIK-015), kanvas menulis
   (HIK-037), unlock level (HIK-029), splash (HIK-013).
3. **P3:** Aksesibilitas (HIK-021), string hardcode (HIK-018), label XP (HIK-030),
   notifikasi (HIK-041), Tentang (HIK-039).

## 8. Rencana Verifikasi UI

- Golden test light + dark untuk 11 layar pada lebar 390 dan 360; smoke test 320 (overflow
  error fail).
- Widget test interaksi: reset sandi + keyboard (tester `viewInsets`), tap kartu →
  bottom sheet → tandai selesai, kuis jawab → hasil → unlock tab, ulasan gagal launch,
  kalender/notifikasi toggle.
- Checklist aksesibilitas: semua `fontSize >= 13`, target sentuh >= 44, `Semantics` untuk
  ikon, kontras teks (min 4.5:1) dicek dengan token.
- Audit i18n: jalankan app locale `en`, grep string Indonesia tersisa.
