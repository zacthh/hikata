import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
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
  testWidgets('A fonts only', (tester) async {
    await tester.runAsync(() async {
      await _loadFont('Poppins', ['assets/fonts/Poppins-Regular.ttf']);
    });
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('hi'))));
    expect(find.text('hi'), findsOneWidget);
    print('A DONE');
  });
}
