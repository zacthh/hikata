import 'package:flutter/material.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/model/kosakata.dart';

class DataKosakata {
  static List<Kosakata> getDaftar(BuildContext context) {
    final isEn = LocaleSettings.currentLocale.languageCode == 'en';

    return [
      // Sapaan (Greetings)
      Kosakata(
        jepang: 'おはよう',
        romaji: 'Ohayou',
        arti: isEn ? 'Good morning' : 'Selamat pagi',
        kategori: isEn ? 'Greetings' : 'Sapaan',
      ),
      Kosakata(
        jepang: 'こんにちは',
        romaji: 'Konnichiwa',
        arti: isEn ? 'Hello / Good afternoon' : 'Halo / Selamat siang',
        kategori: isEn ? 'Greetings' : 'Sapaan',
      ),
      Kosakata(
        jepang: 'こんばんは',
        romaji: 'Konbanwa',
        arti: isEn ? 'Good evening' : 'Selamat malam',
        kategori: isEn ? 'Greetings' : 'Sapaan',
      ),
      Kosakata(
        jepang: 'おやすみなさい',
        romaji: 'Oyasuminasai',
        arti: isEn ? 'Good night' : 'Selamat tidur',
        kategori: isEn ? 'Greetings' : 'Sapaan',
      ),
      Kosakata(
        jepang: 'ありがとう',
        romaji: 'Arigatou',
        arti: isEn ? 'Thank you' : 'Terima kasih',
        kategori: isEn ? 'Greetings' : 'Sapaan',
      ),
      Kosakata(
        jepang: 'すみません',
        romaji: 'Sumimasen',
        arti: isEn ? 'Excuse me / Sorry' : 'Permisi / Maaf',
        kategori: isEn ? 'Greetings' : 'Sapaan',
      ),
      Kosakata(
        jepang: 'ごめんなさい',
        romaji: 'Gomennasai',
        arti: isEn ? 'Sorry' : 'Maaf',
        kategori: isEn ? 'Greetings' : 'Sapaan',
      ),
      Kosakata(
        jepang: 'さようなら',
        romaji: 'Sayounara',
        arti: isEn ? 'Goodbye' : 'Selamat tinggal',
        kategori: isEn ? 'Greetings' : 'Sapaan',
      ),

      // Kata Ganti (Pronouns)
      Kosakata(
        jepang: 'わたし',
        romaji: 'Watashi',
        arti: isEn ? 'I / Me' : 'Saya',
        kategori: isEn ? 'Pronouns' : 'Kata Ganti',
      ),
      Kosakata(
        jepang: 'あなた',
        romaji: 'Anata',
        arti: isEn ? 'You' : 'Kamu',
        kategori: isEn ? 'Pronouns' : 'Kata Ganti',
      ),
      Kosakata(
        jepang: 'かれ',
        romaji: 'Kare',
        arti: isEn ? 'He / Him' : 'Dia (Laki-laki)',
        kategori: isEn ? 'Pronouns' : 'Kata Ganti',
      ),
      Kosakata(
        jepang: 'かのじょ',
        romaji: 'Kanojo',
        arti: isEn ? 'She / Her' : 'Dia (Perempuan)',
        kategori: isEn ? 'Pronouns' : 'Kata Ganti',
      ),
      Kosakata(
        jepang: 'わたしたち',
        romaji: 'Watashitachi',
        arti: isEn ? 'We / Us' : 'Kami / Kita',
        kategori: isEn ? 'Pronouns' : 'Kata Ganti',
      ),

      // Keluarga (Family)
      Kosakata(
        jepang: 'かぞく',
        romaji: 'Kazoku',
        arti: isEn ? 'Family' : 'Keluarga',
        kategori: isEn ? 'Family' : 'Keluarga',
      ),
      Kosakata(
        jepang: 'ちち',
        romaji: 'Chichi',
        arti: isEn ? 'Father (own)' : 'Ayah',
        kategori: isEn ? 'Family' : 'Keluarga',
      ),
      Kosakata(
        jepang: 'はは',
        romaji: 'Haha',
        arti: isEn ? 'Mother (own)' : 'Ibu',
        kategori: isEn ? 'Family' : 'Keluarga',
      ),
      Kosakata(
        jepang: 'あに',
        romaji: 'Ani',
        arti: isEn ? 'Older brother (own)' : 'Kakak laki-laki',
        kategori: isEn ? 'Family' : 'Keluarga',
      ),
      Kosakata(
        jepang: 'あね',
        romaji: 'Ane',
        arti: isEn ? 'Older sister (own)' : 'Kakak perempuan',
        kategori: isEn ? 'Family' : 'Keluarga',
      ),

      // Makanan & Minuman (Food & Drinks)
      Kosakata(
        jepang: 'みず',
        romaji: 'Mizu',
        arti: isEn ? 'Water' : 'Air',
        kategori: isEn ? 'Food & Drinks' : 'Makanan',
      ),
      Kosakata(
        jepang: 'ごはん',
        romaji: 'Gohan',
        arti: isEn ? 'Rice / Meal' : 'Nasi / Makanan',
        kategori: isEn ? 'Food & Drinks' : 'Makanan',
      ),
      Kosakata(
        jepang: 'にく',
        romaji: 'Niku',
        arti: isEn ? 'Meat' : 'Daging',
        kategori: isEn ? 'Food & Drinks' : 'Makanan',
      ),
      Kosakata(
        jepang: 'やさい',
        romaji: 'Yasai',
        arti: isEn ? 'Vegetable' : 'Sayuran',
        kategori: isEn ? 'Food & Drinks' : 'Makanan',
      ),
      Kosakata(
        jepang: 'おちゃ',
        romaji: 'Ocha',
        arti: isEn ? 'Green tea' : 'Teh hijau',
        kategori: isEn ? 'Food & Drinks' : 'Makanan',
      ),

      // Hewan (Animals)
      Kosakata(
        jepang: 'いぬ',
        romaji: 'Inu',
        arti: isEn ? 'Dog' : 'Anjing',
        kategori: isEn ? 'Animals' : 'Hewan',
      ),
      Kosakata(
        jepang: 'ねこ',
        romaji: 'Neko',
        arti: isEn ? 'Cat' : 'Kucing',
        kategori: isEn ? 'Animals' : 'Hewan',
      ),
      Kosakata(
        jepang: 'とり',
        romaji: 'Tori',
        arti: isEn ? 'Bird' : 'Burung',
        kategori: isEn ? 'Animals' : 'Hewan',
      ),
      Kosakata(
        jepang: 'さかな',
        romaji: 'Sakana',
        arti: isEn ? 'Fish' : 'Ikan',
        kategori: isEn ? 'Animals' : 'Hewan',
      ),

      // Hari & Waktu (Time)
      Kosakata(
        jepang: 'きょう',
        romaji: 'Kyou',
        arti: isEn ? 'Today' : 'Hari ini',
        kategori: isEn ? 'Time' : 'Waktu',
      ),
      Kosakata(
        jepang: 'あした',
        romaji: 'Ashita',
        arti: isEn ? 'Tomorrow' : 'Besok',
        kategori: isEn ? 'Time' : 'Waktu',
      ),
      Kosakata(
        jepang: 'きのう',
        romaji: 'Kinou',
        arti: isEn ? 'Yesterday' : 'Kemarin',
        kategori: isEn ? 'Time' : 'Waktu',
      ),
      Kosakata(
        jepang: 'いま',
        romaji: 'Ima',
        arti: isEn ? 'Now' : 'Sekarang',
        kategori: isEn ? 'Time' : 'Waktu',
      ),

      // Tempat (Places)
      Kosakata(
        jepang: 'いえ',
        romaji: 'Ie',
        arti: isEn ? 'House' : 'Rumah',
        kategori: isEn ? 'Places' : 'Tempat',
      ),
      Kosakata(
        jepang: 'がっこう',
        romaji: 'Gakkou',
        arti: isEn ? 'School' : 'Sekolah',
        kategori: isEn ? 'Places' : 'Tempat',
      ),
      Kosakata(
        jepang: 'えき',
        romaji: 'Eki',
        arti: isEn ? 'Station' : 'Stasiun',
        kategori: isEn ? 'Places' : 'Tempat',
      ),
      Kosakata(
        jepang: 'みせ',
        romaji: 'Mise',
        arti: isEn ? 'Shop' : 'Toko',
        kategori: isEn ? 'Places' : 'Tempat',
      ),

      // Warna (Colors)
      Kosakata(
        jepang: 'あか',
        romaji: 'Aka',
        arti: isEn ? 'Red' : 'Merah',
        kategori: isEn ? 'Colors' : 'Warna',
      ),
      Kosakata(
        jepang: 'あお',
        romaji: 'Ao',
        arti: isEn ? 'Blue' : 'Biru',
        kategori: isEn ? 'Colors' : 'Warna',
      ),
      Kosakata(
        jepang: 'しろ',
        romaji: 'Shiro',
        arti: isEn ? 'White' : 'Putih',
        kategori: isEn ? 'Colors' : 'Warna',
      ),
      Kosakata(
        jepang: 'くろ',
        romaji: 'Kuro',
        arti: isEn ? 'Black' : 'Hitam',
        kategori: isEn ? 'Colors' : 'Warna',
      ),

      // Angka Dasar (Numbers)
      Kosakata(
        jepang: 'いち',
        romaji: 'Ichi',
        arti: isEn ? 'One' : 'Satu',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'に',
        romaji: 'Ni',
        arti: isEn ? 'Two' : 'Dua',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'さん',
        romaji: 'San',
        arti: isEn ? 'Three' : 'Tiga',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'し / よん',
        romaji: 'Shi / Yon',
        arti: isEn ? 'Four' : 'Empat',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'ご',
        romaji: 'Go',
        arti: isEn ? 'Five' : 'Lima',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'ろく',
        romaji: 'Roku',
        arti: isEn ? 'Six' : 'Enam',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'なな',
        romaji: 'Nana',
        arti: isEn ? 'Seven' : 'Tujuh',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'はち',
        romaji: 'Hachi',
        arti: isEn ? 'Eight' : 'Delapan',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'きゅう',
        romaji: 'Kyuu',
        arti: isEn ? 'Nine' : 'Sembilan',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
      Kosakata(
        jepang: 'じゅう',
        romaji: 'Juu',
        arti: isEn ? 'Ten' : 'Sepuluh',
        kategori: isEn ? 'Numbers' : 'Angka',
      ),
    ];
  }
}
