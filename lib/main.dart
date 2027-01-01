import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:ppkd_b6/firebase_options.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/provider/provider_misi.dart';
import 'package:ppkd_b6/provider/provider_profil.dart';
import 'package:ppkd_b6/provider/provider_autentikasi.dart';
import 'package:ppkd_b6/layar/layar_splash.dart';
import 'package:ppkd_b6/layar/pengenalan/pilih_bahasa.dart';
import 'package:ppkd_b6/layanan/layanan_notifikasi.dart';
import 'package:ppkd_b6/layanan/layanan_pelafalan.dart';
import 'package:ppkd_b6/layanan/layanan_tema.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  await PronunciationService.init();
  await ThemeService.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final prefs = await SharedPreferences.getInstance();
  final savedLang = prefs.getString('selected_language') ?? 'id';
  LocaleSettings.setLocaleRaw(savedLang);
  AppLanguage.current = savedLang;

  // Jadwalkan ulang pengingat "lama tidak membuka app" setiap kali app dibuka.
  await NotificationService.scheduleInactivityReminder();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileProvider()..loadProfileData(),
        ),
        ChangeNotifierProvider(
          create: (_) => MissionProvider()..loadMissions(),
        ),
      ],
      child: TranslationProvider(child: const MyApp()),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ThemeService.themeModeNotifier.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ThemeService.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Setiap app kembali ke depan, geser lagi jadwal pengingat inaktivitas.
    if (state == AppLifecycleState.resumed) {
      NotificationService.scheduleInactivityReminder();
    }
  }

  void _onThemeChanged() => setState(() {});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: TranslationProvider.of(context).translations.common.appName,
      theme: AppThemes.light,
      darkTheme: AppThemes.dark,
      themeMode: ThemeService.themeModeNotifier.value,
      locale: TranslationProvider.of(context).locale.flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: SplashScreen(),
    );
  }
}



