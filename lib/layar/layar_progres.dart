// lib/screen/layar_progres.dart
//
// Layar progres belajar — streak, persentase, statistik, dan pengingat.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/layanan/layanan_notifikasi.dart';
import 'package:ppkd_b6/layanan/layanan_progres.dart';
import 'package:ppkd_b6/model/model_progres.dart';
import 'package:ppkd_b6/provider/provider_profil.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/widget/progres/kartu_pengingat_belajar.dart';
import 'package:ppkd_b6/widget/progres/kartu_progres_persen.dart';
import 'package:ppkd_b6/widget/progres/kartu_streak_progres.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LayarProgres extends StatefulWidget {
  const LayarProgres({super.key});

  @override
  State<LayarProgres> createState() => _LayarProgresState();
}

class _LayarProgresState extends State<LayarProgres> {
  // ─── State Data ────────────────────────────────────────────────────────────
  bool _isLoading = true;
  bool _hasError = false;
  late AppProgressModel _progress;
  bool _reminderEnabled = false;
  int _reminderHour = 20;
  int _reminderMinute = 0;
  String _nextReminderText = '';
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final prog = await ProgressService.getProgress();
      final prefs = await SharedPreferences.getInstance();

      if (mounted) {
        setState(() {
          _progress = prog;
          _reminderEnabled = prefs.getBool('reminder_enabled') ?? false;
          _reminderHour = prefs.getInt('reminder_hour') ?? 20;
          _reminderMinute = prefs.getInt('reminder_minute') ?? 0;
          _isLoading = false;
        });
        if (_reminderEnabled) {
          _refreshCountdown();
          _startCountdownTimer();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  // ─── Aksi Pengingat ────────────────────────────────────────────────────────
  Future<void> _toggleReminder(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reminder_enabled', value);
    setState(() => _reminderEnabled = value);

    if (value) {
      await NotificationService.requestPermissions();
      await NotificationService.scheduleDailyReminder(
        hour: _reminderHour,
        minute: _reminderMinute,
      );
      _refreshCountdown();
      _startCountdownTimer();
      if (!mounted) return;
      _showSnackbar(
        context.t.progress.reminderActive(
          time: _formatTime(_reminderHour, _reminderMinute),
        ),
      );
    } else {
      await NotificationService.cancelAll();
      _countdownTimer?.cancel();
      _countdownTimer = null;
      setState(() => _nextReminderText = '');
      if (!mounted) return;
      _showSnackbar(context.t.progress.reminderDisabled);
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
    );

    if (picked != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('reminder_hour', picked.hour);
      await prefs.setInt('reminder_minute', picked.minute);
      setState(() {
        _reminderHour = picked.hour;
        _reminderMinute = picked.minute;
      });

      if (_reminderEnabled) {
        await NotificationService.scheduleDailyReminder(
          hour: picked.hour,
          minute: picked.minute,
        );
        _refreshCountdown();
        _startCountdownTimer();
        if (!context.mounted) return;
        _showSnackbar(
          context.t.progress.reminderUpdated(
            time: _formatTime(picked.hour, picked.minute),
          ),
        );
      }
    }
  }

  String _formatTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  void _refreshCountdown() {
    if (!_reminderEnabled) {
      setState(() => _nextReminderText = '');
      return;
    }

    final now = DateTime.now();
    DateTime nextReminder = DateTime(
      now.year,
      now.month,
      now.day,
      _reminderHour,
      _reminderMinute,
    );

    if (!nextReminder.isAfter(now)) {
      nextReminder = nextReminder.add(Duration(days: 1));
    }

    final difference = nextReminder.difference(now);
    final totalMinutes = difference.inMinutes;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    final nextText = context.t.progress.reminderLeft(
      hours: hours.toString(),
      minutes: minutes.toString(),
    );

    if (mounted) {
      setState(() => _nextReminderText = nextText);
    }
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _refreshCountdown();
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _showSnackbar(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: TextStyle(fontFamily: 'Poppins')),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─── UI Utama ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryGreen),
        ),
      );
    }

    if (_hasError) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 64,
                  color: Colors.red.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  context.t.errors.loadFailed,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    color: context.hiKata.textPrimary,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _loadData,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(context.t.errors.retry),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(fontFamily: 'Poppins'),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final totalUnlocked =
        _progress.unlockedHiraganaLevels + _progress.unlockedKatakanaLevels;
    final colors = context.hiKata;

    return Scaffold(
      backgroundColor: context.hiKata.cardBackground,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            backgroundColor: AppColors.primaryGreen,
            pinned: true,
            elevation: 0,
            centerTitle: true,
            expandedHeight: 80,
            collapsedHeight: 70,
            toolbarHeight: 70,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: true,
              titlePadding: const EdgeInsets.only(bottom: 20),
              title: Text(
                context.t.progress.learningProgress,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: 160,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KartuStreakProgres(dailyStreak: _progress.dailyStreak),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: KartuProgresPersen(
                          title: 'Hiragana',
                          progress: _progress.progressHiragana,
                          accentColor: const Color(0xFF2E9E5B),
                          badgeBg: colors.lightBackground,
                          icon: 'あ',
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: KartuProgresPersen(
                          title: 'Katakana',
                          progress: _progress.progressKatakana,
                          accentColor: const Color(0xFF2E9E5B),
                          badgeBg: colors.tableCardBgKatakana,
                          icon: 'ア',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildKartuStatistik(totalUnlocked),
                  const SizedBox(height: 32),
                  Text(
                    context.t.progress.studyReminders,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  KartuPengingatBelajar(
                    reminderEnabled: _reminderEnabled,
                    reminderHour: _reminderHour,
                    reminderMinute: _reminderMinute,
                    nextReminderText: _nextReminderText,
                    onToggle: _toggleReminder,
                    onPilihWaktu: () => _selectTime(context),
                    formatWaktu: _formatTime,
                  ),
                  const SizedBox(
                    height: 40,
                  ), // Extra space to make it look intentionally scrollable
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Komponen Layar ────────────────────────────────────────────────────────
  // _buildHeader has been replaced by SliverAppBar above

  Widget _buildKartuStatistik(int totalUnlocked) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.cardDecorationOf(
        context,
      ).copyWith(borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatColumn(
            icon: Icons.lock_open_rounded,
            iconColor: AppColors.primaryGreen,
            value: '$totalUnlocked',
          ),
          Container(height: 30, width: 1, color: context.hiKata.divider),
          _StatColumn(
            icon: Icons.quiz_outlined,
            iconColor: const Color(0xFFE65100),
            value: '${_progress.totalQuizCompleted}',
          ),
          Container(height: 30, width: 1, color: context.hiKata.divider),
          _StatColumn(
            icon: Icons.emoji_events_rounded,
            iconColor: const Color(0xFFFFB300),
            value: '${context.watch<ProfileProvider>().totalXP}',
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;

  const _StatColumn({
    required this.icon,
    required this.iconColor,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: iconColor, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: context.hiKata.textPrimary,
          ),
        ),
      ],
    );
  }
}
