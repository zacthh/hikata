class Kosakata {
  final String jepang; // Karakter Hiragana/Katakana/Kanji
  final String romaji; // Cara baca (Romaji)
  final String arti;   // Arti dalam bahasa Indonesia
  final String kategori; // Kategori (misal: Sapaan, Angka, Keluarga)

  const Kosakata({
    required this.jepang,
    required this.romaji,
    required this.arti,
    required this.kategori,
  });
}
