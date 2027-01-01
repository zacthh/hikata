import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('C capture', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: const MaterialApp(home: Scaffold(body: Center(child: Text('hi'))))));
    await tester.pump();
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('C:/Users/MSI 1650/AppData/Local/Temp/opencode/probeC.png').writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
      print('C WROTE');
    });
    print('C DONE');
  });
}
