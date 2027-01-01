import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('probe jp fonts', (tester) async {
    await tester.runAsync(() async {
      await _loadFont('Poppins', [
        'assets/fonts/Poppins-Regular.ttf',
        'assets/fonts/Poppins-Medium.ttf',
        'assets/fonts/Poppins-Bold.ttf',
      ]);
      await _loadFont('Henny_Penny', ['assets/fonts/HennyPenny-Regular.ttf']);
      await _loadFont('MaterialIcons', [
        r'C:\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
      ]);
      await _loadFont('HikataJP', [r'C:\Windows\Fonts\msgothic.ttc']);
      await _loadFont('HikataJP2', [r'C:\Windows\Fonts\YuGothR.ttc']);
      await _loadFont('HikataEmoji', [r'C:\Windows\Fonts\seguiemj.ttf']);
    });

    final theme = ThemeData(
      fontFamily: 'Poppins',
      fontFamilyFallback: const ['HikataJP', 'HikataJP2', 'HikataEmoji'],
    );
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme,
          home: const Scaffold(
            backgroundColor: Color(0xFF2E9E5B),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Hiragana あいうえお ア 漢字 話',
                      style: TextStyle(fontSize: 28, fontFamily: 'Poppins', color: Colors.white)),
                  Text('Beranda · Kamus · 🍣🐼🔥',
                      style: TextStyle(fontSize: 20, color: Colors.white)),
                  Icon(Icons.home_rounded, size: 48, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('C:/Users/MSI 1650/AppData/Local/Temp/opencode/probeD.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });
    print('PROBE D DONE');
  });
}
