import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return Platform.isAndroid ||
        Platform.isIOS ||
        Platform.isMacOS ||
        Platform.isLinux;
  }

  static Future<void> init() async {
    if (!_isSupportedPlatform) return;
    try {
      tz.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (e) {
        // Fallback in case of timezone database failures
      }
      AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@drawable/ic_notif');
      DarwinInitializationSettings initializationSettingsDarwin =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );
      InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsDarwin,
      );
      await _notificationsPlugin.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          // Handle notification click if needed
        },
      );
    } catch (e) {
      debugPrint("NotificationService initialization error: $e");
    }
  }

  static Future<bool> requestPermissions() async {
    if (!_isSupportedPlatform) return false;
    try {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImplementation != null) {
        await androidImplementation.requestNotificationsPermission();
      }
      final iosImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosImplementation != null) {
        await iosImplementation.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
      }
      return true;
    } catch (e) {
      debugPrint("NotificationService requestPermissions error: $e");
      return false;
    }
  }

  static Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    if (!_isSupportedPlatform) return;
    try {
      await cancelAll();

      final prefs = await SharedPreferences.getInstance();
      final dailyGoalIndex = prefs.getInt('daily_goal_index') ?? 1;

      String bodyText;
      switch (dailyGoalIndex) {
        case 0:
          bodyText = t.notifications.dailyBodyRelaxed;
          break;
        case 1:
          bodyText = t.notifications.dailyBodyRegular;
          break;
        case 2:
          bodyText = t.notifications.dailyBodySerious;
          break;
        case 3:
          bodyText = t.notifications.dailyBodyIntense;
          break;
        default:
          bodyText = t.notifications.dailyBody;
      }

      await _notificationsPlugin.zonedSchedule(
        id: 101,
        title: t.notifications.dailyTitle,
        body: bodyText,
        scheduledDate: _nextInstanceOfTime(hour, minute),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder_channel_id',
            'Daily Study Reminders',
            channelDescription:
                'Mengingatkan belajar Hiragana & Katakana setiap hari',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            largeIcon: DrawableResourceAndroidBitmap('notif_logo'),
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            presentBadge: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint("NotificationService scheduleDailyReminder error: $e");
    }
  }

  /// Pengingat "lama tidak membuka aplikasi".
  ///
  /// Dipanggil setiap kali aplikasi dibuka: jadwal lama dibatalkan lalu
  /// dijadwalkan ulang 24 jam ke depan (+ susulan 48 jam). Jadi notifikasi
  /// hanya muncul kalau pengguna benar-benar tidak membuka app seharian.
  static Future<void> scheduleInactivityReminder() async {
    if (!_isSupportedPlatform) return;
    try {
      final String title = t.notifications.inactivityTitle;
      final String body = t.notifications.inactivityBody;

      const NotificationDetails details = NotificationDetails(
        android: AndroidNotificationDetails(
          'inactivity_reminder_channel_id',
          'Inactivity Reminders',
          channelDescription:
              'Mengingatkan kembali belajar jika lama tidak membuka aplikasi',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          largeIcon: DrawableResourceAndroidBitmap('notif_logo'),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          presentBadge: true,
        ),
      );

      await _notificationsPlugin.cancel(id: 102);
      await _notificationsPlugin.cancel(id: 103);

      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      await _notificationsPlugin.zonedSchedule(
        id: 102,
        title: title,
        body: body,
        scheduledDate: now.add(const Duration(hours: 24)),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      await _notificationsPlugin.zonedSchedule(
        id: 103,
        title: title,
        body: body,
        scheduledDate: now.add(const Duration(hours: 48)),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint("NotificationService scheduleInactivityReminder error: $e");
    }
  }

  // ─── Helper TES (hapus sebelum rilis) ───────────────────────────────────────

  /// Tampilkan notifikasi seketika — buat ngecek izin & channel sudah benar.
  static Future<void> showTestNow() async {
    if (!_isSupportedPlatform) return;
    await requestPermissions();
    await _notificationsPlugin.show(
      id: 999,
      title: t.notifications.testTitle,
      body: t.notifications.testBody,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'test_channel_id',
          'Test',
          importance: Importance.max,
          priority: Priority.high,
          largeIcon: DrawableResourceAndroidBitmap('notif_logo'),
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// Jadwalkan notifikasi 10 detik lagi — menguji jalur `zonedSchedule`
  /// (mekanisme yang sama dipakai pengingat inaktivitas).
  static Future<void> showTestScheduled() async {
    if (!_isSupportedPlatform) return;
    await requestPermissions();
    final tz.TZDateTime when = tz.TZDateTime.now(
      tz.local,
    ).add(const Duration(seconds: 10));
    await _notificationsPlugin.zonedSchedule(
      id: 998,
      title: t.notifications.testScheduledTitle,
      body: t.notifications.testScheduledBody,
      scheduledDate: when,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'test_channel_id',
          'Test',
          importance: Importance.max,
          priority: Priority.high,
          largeIcon: DrawableResourceAndroidBitmap('notif_logo'),
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────

  static Future<void> cancelAll() async {
    if (!_isSupportedPlatform) return;

    try {
      await _notificationsPlugin.cancel(id: 101);
    } catch (e) {
      debugPrint("NotificationService cancelAll error: $e");
    }
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(Duration(days: 1));
    }
    return scheduledDate;
  }
}
