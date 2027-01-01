// tool/gen_notif_icon.dart
//
// Generator ikon notifikasi Android (status bar) dari logo aplikasi.
// Android mewajibkan small icon berupa SILUET PUTIH dengan latar transparan,
// jadi script ini mengubah logo menjadi siluet putih lalu mengekspornya ke
// seluruh density (mdpi..xxxhdpi) sebagai res/drawable-*/ic_notif.png.
//
// Jalankan: dart run tool/gen_notif_icon.dart

import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

const String sourcePath = 'assets/icon/Hikatanotext.png';
const String iconName = 'ic_notif';

// Ukuran ikon notifikasi per density (px) + padding internal.
const Map<String, int> densities = {
  'drawable-mdpi': 24,
  'drawable-hdpi': 36,
  'drawable-xhdpi': 48,
  'drawable-xxhdpi': 72,
  'drawable-xxxhdpi': 96,
};

void main() {
  final file = File(sourcePath);
  if (!file.existsSync()) {
    stderr.writeln('Sumber tidak ditemukan: $sourcePath');
    exit(1);
  }

  final src = img.decodeImage(file.readAsBytesSync());
  if (src == null) {
    stderr.writeln('Gagal decode: $sourcePath');
    exit(1);
  }

  // Masker siluet berbasis "bukan-putih": logo ini berupa objek berwarna di
  // atas latar putih/transparan, jadi foreground = piksel yang cukup opak DAN
  // cukup jauh dari putih (daun hijau + mata gelap), bukan lingkaran putihnya.
  const double whiteCut = 236; // >= ini dianggap latar putih
  const double rampWidth = 40; // lebar transisi anti-alias menuju putih

  final mask = img.Image(width: src.width, height: src.height, numChannels: 4);
  int fg = 0;
  int minX = src.width, minY = src.height, maxX = 0, maxY = 0;

  for (int y = 0; y < src.height; y++) {
    for (int x = 0; x < src.width; x++) {
      final p = src.getPixel(x, y);
      final srcA = p.a / 255.0;
      final whiteness = (p.r + p.g + p.b) / 3.0;

      // 1.0 di area berwarna, turun mulus ke 0.0 saat mendekati putih.
      double t = (whiteCut - whiteness) / rampWidth;
      if (t < 0) t = 0;
      if (t > 1) t = 1;

      final alpha = (255 * t * srcA).round();
      mask.setPixelRgba(x, y, 255, 255, 255, alpha);
      if (alpha > 30) {
        fg++;
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
  }

  const bool hasAlpha = true; // info diagnostik saja

  final fgPct = (fg / (src.width * src.height) * 100);
  stdout.writeln('Sumber       : $sourcePath (${src.width}x${src.height})');
  stdout.writeln('Mode masker  : bukan-putih (hasAlpha=$hasAlpha)');
  stdout.writeln('Foreground   : ${fgPct.toStringAsFixed(1)}%');

  if (fg == 0) {
    stderr.writeln('Tidak ada foreground terdeteksi — periksa logo sumber.');
    exit(1);
  }

  // 3) Crop ke bounding box biar siluet pas (tanpa banyak ruang kosong).
  final cropped = img.copyCrop(
    mask,
    x: minX,
    y: minY,
    width: maxX - minX + 1,
    height: maxY - minY + 1,
  );

  // 4) Untuk tiap density: muat siluet ke kanvas kotak dgn padding ~16%.
  int written = 0;
  densities.forEach((dir, size) {
    final content = (size * 0.84).round(); // sisakan padding di tepi
    final scale = content / math.max(cropped.width, cropped.height);
    final resized = img.copyResize(
      cropped,
      width: (cropped.width * scale).round(),
      height: (cropped.height * scale).round(),
      interpolation: img.Interpolation.cubic,
    );

    final canvas = img.Image(width: size, height: size, numChannels: 4);
    // pastikan transparan penuh
    img.fill(canvas, color: img.ColorRgba8(255, 255, 255, 0));
    img.compositeImage(
      canvas,
      resized,
      dstX: ((size - resized.width) / 2).round(),
      dstY: ((size - resized.height) / 2).round(),
    );

    final outDir = Directory('android/app/src/main/res/$dir');
    outDir.createSync(recursive: true);
    final outFile = File('${outDir.path}/$iconName.png');
    outFile.writeAsBytesSync(img.encodePng(canvas));
    stdout.writeln('  -> ${outFile.path} (${size}x$size)');
    written++;
  });

  stdout.writeln('Selesai: $written file ic_notif.png dibuat.');
}
