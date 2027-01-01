// Stage 1 screenshot harness.
//
// Renders the real Hikata widgets with in-memory Firebase fakes and sample
// data, at width 390 / DPR 2, then saves full-page PNGs to test/_screenshots.
// No files under lib/ are modified by this harness.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart'
    as fsp;
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart'
    as fap;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart'
    as fcp;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ppkd_b6/data/data_hiragana.dart';
import 'package:ppkd_b6/data/data_katakana.dart';
import 'package:ppkd_b6/firebase_options.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/layar/kuis/layar_hasil_kuis.dart';
import 'package:ppkd_b6/layar/kuis/layar_kuis.dart';
import 'package:ppkd_b6/layar/layar_papan_peringkat.dart';
import 'package:ppkd_b6/layar/pembelajaran/layar_hiragana.dart';
import 'package:ppkd_b6/layar/pembelajaran/layar_katakana.dart';
import 'package:ppkd_b6/layar/pembelajaran/layar_panduan_aksara.dart';
import 'package:ppkd_b6/layar/pembelajaran/layar_tabel_pengenalan.dart';
import 'package:ppkd_b6/layar/tata_utama.dart';
import 'package:ppkd_b6/provider/provider_misi.dart';
import 'package:ppkd_b6/provider/provider_profil.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/layanan/layanan_tema.dart';

import '_screenshot_support/fake_firebase.dart';

const double _logicalWidth = 390;
const double _dpr = 2.0;
const double _phoneHeight = 844;

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(
      Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)),
    );
  }
  await loader.load();
}

Future<void> _loadFonts() async {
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
}

ThemeData _themeWithFallback() {
  const fallback = ['HikataJP', 'HikataJP2', 'HikataEmoji'];
  final base = AppThemes.light;
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamilyFallback: fallback),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamilyFallback: fallback),
  );
}

String _two(int n) => n.toString().padLeft(2, '0');

String _dateStr(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

void _seedData(FakeFirebaseFirestorePlatform firestore) {
  final now = DateTime.now();
  final todayStr = _dateStr(now);
  final todayStart = DateTime(now.year, now.month, now.day, 10, 15);

  firestore.seed('users/u1', {
    'id': 'u1',
    'name': 'Ayu Lestari',
    'nama': 'Ayu Lestari',
    'email': 'ayu.lestari@email.com',
    'avatar': '🐼',
    'photoUrl': null,
    'xp': 1250,
    'level': 13,
    'current_streak': 7,
    'best_streak': 12,
    'last_study_date': todayStr,
    'hiragana_percent': 0.26,
    'katakana_percent': 0.13,
    'hiragana_level': 3,
    'katakana_level': 2,
    'script_guide_level': 4,
    'createdAt': Timestamp.fromDate(DateTime(2025, 11, 3)),
  });

  // Learned characters: 24 hiragana + 12 katakana.
  final hiraganaChars = HiraganaData.allTableChars.take(24).toList();
  for (var i = 0; i < hiraganaChars.length; i++) {
    final c = hiraganaChars[i].character;
    final isToday = i < 3;
    final ts = DateTime(
      now.year,
      now.month,
      now.day,
      9,
      5 + i,
    );
    firestore.seed('users/u1/learned_characters/$c', {
      'character': c,
      'created_at': Timestamp.fromDate(ts),
      'created_at_str': isToday
          ? '${todayStr}T09:${_two(5 + i)}:00.000'
          : '${_dateStr(now.subtract(const Duration(days: 3)))}T09:15:00.000',
    });
  }
  final katakanaChars = KatakanaData.allTableChars.take(12).toList();
  for (var i = 0; i < katakanaChars.length; i++) {
    final c = katakanaChars[i].character;
    firestore.seed('users/u1/learned_characters/$c', {
      'character': c,
      'created_at': Timestamp.fromDate(
        DateTime(now.year, now.month, now.day - 2, 14, i),
      ),
      'created_at_str':
          '${_dateStr(now.subtract(const Duration(days: 2)))}T14:${_two(i)}:00.000',
    });
  }

  // Quiz history (used by profile stats, progress stats, daily missions).
  final history = <Map<String, dynamic>>[
    {
      'id': 'q1',
      'quiz_type': 'mixed',
      'score': 9,
      'total': 10,
      'created_at': Timestamp.fromDate(todayStart),
    },
    {
      'id': 'q2',
      'quiz_type': 'hiragana',
      'score': 10,
      'total': 10,
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
    },
    {
      'id': 'q3',
      'quiz_type': 'mixed',
      'score': 8,
      'total': 10,
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
    },
    {
      'id': 'q4',
      'quiz_type': 'katakana',
      'score': 8,
      'total': 10,
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 3))),
    },
    {
      'id': 'q5',
      'quiz_type': 'hiragana',
      'score': 7,
      'total': 10,
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 4))),
    },
    {
      'id': 'q6',
      'quiz_type': 'mixed',
      'score': 6,
      'total': 10,
      'created_at': Timestamp.fromDate(now.subtract(const Duration(days: 5))),
    },
  ];
  for (final q in history) {
    final id = q['id'] as String;
    firestore.seed('users/u1/quiz_history/$id', {
      'quiz_type': q['quiz_type'],
      'score': q['score'],
      'total': q['total'],
      'created_at': q['created_at'],
    });
  }

  // Today's claimed mission: lesson already claimed; quiz and streak ready.
  firestore.seed('users/u1/claimed_missions/${todayStr}_lesson', {
    'date': todayStr,
    'mission_type': 'lesson',
    'xp_reward': 50,
    'created_at': Timestamp.fromDate(todayStart),
  });

  // Achievements unlocked for 1250 XP.
  for (final badge in [
    'badge_pemula',
    'badge_pelajar',
    'badge_terampil',
    'badge_ahli',
  ]) {
    firestore.seed('users/u1/achievements/$badge', {
      'id': badge,
      'unlocked_at': Timestamp.fromDate(DateTime(2026, 10, 12)),
    });
  }

  // Leaderboard community.
  final others = <Map<String, dynamic>>[
    {'id': 'u2', 'nama': 'Rina Kusuma', 'xp': 1840, 'level': 19, 'avatar': '🦊'},
    {'id': 'u3', 'nama': 'Bima Pratama', 'xp': 1520, 'level': 16, 'avatar': '🐱'},
    {'id': 'u4', 'nama': 'Dimas Saputra', 'xp': 1120, 'level': 12, 'avatar': '🐯'},
    {'id': 'u5', 'nama': 'Sinta Maharani', 'xp': 960, 'level': 10, 'avatar': '🐰'},
    {'id': 'u6', 'nama': 'Fajar Nugroho', 'xp': 780, 'level': 8, 'avatar': '🐻'},
    {'id': 'u7', 'nama': 'Nadia Putri', 'xp': 640, 'level': 7, 'avatar': '🐼'},
    {'id': 'u8', 'nama': 'Rizky Ramadhan', 'xp': 410, 'level': 5, 'avatar': '🐨'},
    {'id': 'u9', 'nama': 'Putri Amelia', 'xp': 250, 'level': 3, 'avatar': '🐸'},
    {'id': 'u10', 'nama': 'Bagus Setiawan', 'xp': 90, 'level': 1, 'avatar': '🐧'},
  ];
  for (final u in others) {
    final id = u['id'] as String;
    firestore.seed('users/$id', {
      'id': id,
      'name': u['nama'],
      'nama': u['nama'],
      'email': '${id}@email.com',
      'xp': u['xp'],
      'level': u['level'],
      'avatar': u['avatar'],
    });
  }
}

Widget _wrapApp({
  required GlobalKey boundaryKey,
  required Widget home,
  required ProfileProvider profile,
  required MissionProvider mission,
}) {
  return RepaintBoundary(
    key: boundaryKey,
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileProvider>.value(value: profile),
        ChangeNotifierProvider<MissionProvider>.value(value: mission),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _themeWithFallback(),
          locale: const Locale('id'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: home,
        ),
      ),
    ),
  );
}

Future<void> _pumpFor(
  WidgetTester tester, {
  int milliseconds = 1200,
  int step = 100,
}) async {
  final steps = (milliseconds / step).ceil();
  for (var i = 0; i < steps; i++) {
    await tester.pump(Duration(milliseconds: step));
  }
}

double _maxVerticalScrollExtent(WidgetTester tester) {
  var maxExtent = 0.0;
  for (final element in find.byType(Scrollable).evaluate()) {
    final widget = element.widget as Scrollable;
    if (widget.axisDirection != AxisDirection.down &&
        widget.axisDirection != AxisDirection.up) {
      continue;
    }
    final state = (element as StatefulElement).state as ScrollableState;
    if (!state.position.hasContentDimensions) continue;
    final extent = state.position.maxScrollExtent;
    if (extent.isFinite && extent > maxExtent) {
      maxExtent = extent;
    }
  }
  return maxExtent;
}

void _setViewport(WidgetTester tester, double height) {
  tester.view.devicePixelRatio = _dpr;
  tester.view.physicalSize = Size(_logicalWidth * _dpr, height * _dpr);
}

Future<void> _savePng(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  final outputDir = Directory('test/_screenshots');
  if (!outputDir.existsSync()) {
    outputDir.createSync(recursive: true);
  }
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: _dpr);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    File('${outputDir.path}/$name.png')
        .writeAsBytesSync(byteData!.buffer.asUint8List());
    image.dispose();
  });
  // Keep Flutter test output readable.
  // ignore: avoid_print
  print('CAPTURED $name');
}

Future<void> _fitHeightAndCapture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  for (var attempt = 0; attempt < 4; attempt++) {
    final extra = _maxVerticalScrollExtent(tester);
    if (extra <= 0.5) break;
    final currentHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final nextHeight = math.min(currentHeight + extra + 1, 12000.0);
    if (nextHeight <= currentHeight + 0.5) break;
    _setViewport(tester, nextHeight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
  }
  await _savePng(tester, boundaryKey, name);
}

Future<void> _pumpScreenAndCapture(
  WidgetTester tester, {
  required Widget widget,
  required String name,
  required ProfileProvider profile,
  required MissionProvider mission,
  int waitMilliseconds = 1200,
  Future<void> Function(WidgetTester tester)? afterWait,
}) async {
  _setViewport(tester, _phoneHeight);
  final key = GlobalKey();
  await tester.pumpWidget(
    _wrapApp(
      boundaryKey: key,
      home: widget,
      profile: profile,
      mission: mission,
    ),
  );
  await _pumpFor(tester, milliseconds: waitMilliseconds);
  if (afterWait != null) {
    await afterWait(tester);
  }
  await _fitHeightAndCapture(tester, key, name);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Stage 1 real-app screenshots', (tester) async {
    await tester.runAsync(_loadFonts);

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async {
        if (call.method == 'getMaxSpeechInputLength') return 4000;
        return 1;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async => 1,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (call) async => 1,
    );

    SharedPreferences.setMockInitialValues({
      'reminder_enabled': true,
      'reminder_hour': 20,
      'reminder_minute': 0,
      'app_theme_mode': 'light',
    });

    fcp.FirebasePlatform.instance = FakeFirebasePlatform();
    fap.FirebaseAuthPlatform.instance = FakeFirebaseAuthPlatform(
      uid: 'u1',
      email: 'ayu.lestari@email.com',
      displayName: 'Ayu Lestari',
    );
    final firestore = FakeFirebaseFirestorePlatform();
    fsp.FirebaseFirestorePlatform.instance = firestore;
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _seedData(firestore);

    LocaleSettings.setLocaleRaw('id');
    ThemeService.themeModeNotifier.value = ThemeMode.light;

    final profile = ProfileProvider();
    final mission = MissionProvider();
    await tester.runAsync(() async {
      await profile.loadProfileData();
      await mission.loadMissions();
    });

    // ---------------------------------------------------------------------
    // Main shell tabs (Beranda, Kamus, Progres, Profil) with bottom nav.
    // ---------------------------------------------------------------------
    _setViewport(tester, _phoneHeight);
    final shellKey = GlobalKey();
    await tester.pumpWidget(
      _wrapApp(
        boundaryKey: shellKey,
        home: const TataUtama(),
        profile: profile,
        mission: mission,
      ),
    );
    await _pumpFor(tester, milliseconds: 1800);

    final tabNames = ['beranda', 'kamus', 'progres', 'profil'];
    for (var i = 0; i < tabNames.length; i++) {
      _setViewport(tester, _phoneHeight);
      final shellState = tester.state<StateTataUtama>(find.byType(TataUtama));
      shellState.setTab(i);
      await _pumpFor(tester, milliseconds: 900);
      await _fitHeightAndCapture(tester, shellKey, '0${i + 1}_${tabNames[i]}');
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));

    // ---------------------------------------------------------------------
    // Standalone main pages.
    // ---------------------------------------------------------------------
    await _pumpScreenAndCapture(
      tester,
      widget: const LayarHiragana(),
      name: '05_hiragana',
      profile: profile,
      mission: mission,
      waitMilliseconds: 1400,
    );
    await _pumpScreenAndCapture(
      tester,
      widget: const LayarKatakana(),
      name: '06_katakana',
      profile: profile,
      mission: mission,
      waitMilliseconds: 1400,
    );
    await _pumpScreenAndCapture(
      tester,
      widget: const LayarPanduanAksara(),
      name: '07_panduan_aksara',
      profile: profile,
      mission: mission,
      waitMilliseconds: 1000,
    );
    await _pumpScreenAndCapture(
      tester,
      widget: const LayarTabelPengenalan(),
      name: '08_tabel_huruf',
      profile: profile,
      mission: mission,
      waitMilliseconds: 1200,
    );
    await _pumpScreenAndCapture(
      tester,
      widget: const LayarPapanPeringkat(),
      name: '09_papan_peringkat',
      profile: profile,
      mission: mission,
      waitMilliseconds: 1200,
    );
    await _pumpScreenAndCapture(
      tester,
      widget: const QuizScreen(mode: 'mixed', isListening: false),
      name: '10_kuis',
      profile: profile,
      mission: mission,
      waitMilliseconds: 900,
    );
    await _pumpScreenAndCapture(
      tester,
      widget: const QuizResultScreen(
        score: 7,
        total: 10,
        mode: 'mixed',
        levelIndex: null,
        isListening: false,
        durationSeconds: 95,
      ),
      name: '11_hasil_kuis',
      profile: profile,
      mission: mission,
      waitMilliseconds: 4500,
    );

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
