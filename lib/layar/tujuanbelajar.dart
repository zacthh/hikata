import 'package:flutter/material.dart';
import 'package:ppkd_b6/layar/tata_utama.dart';
import 'package:ppkd_b6/widget/umum/tombol_lanjut.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ppkd_b6/layar/masuk.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ppkd_b6/layanan/layanan_notifikasi.dart';

class ReasonResultScreen extends StatefulWidget {
  final String reason;
  final bool isUpdate;

  const ReasonResultScreen({super.key, required this.reason, this.isUpdate = false});

  @override
  State<ReasonResultScreen> createState() => _ReasonResultScreenState();
}

class _ReasonResultScreenState extends State<ReasonResultScreen>
    with SingleTickerProviderStateMixin {
  int _selectedGoalIndex = -1; // Default to unselected

  List<Map<String, String>> dailyGoals(BuildContext context) => [
    {
      "name": context.t.goals.goalRelaxed,
      "time": context.t.goals.time5m,
      "desc": context.t.goals.descRelaxed,
      "badge": "🌟",
    },
    {
      "name": context.t.goals.goalRegular,
      "time": context.t.goals.time10m,
      "desc": context.t.goals.descRegular,
      "badge": "⚡",
    },
    {
      "name": context.t.goals.goalSerious,
      "time": context.t.goals.time15m,
      "desc": context.t.goals.descSerious,
      "badge": "🔥",
    },
    {
      "name": context.t.goals.goalIntense,
      "time": context.t.goals.time20m,
      "desc": context.t.goals.descIntense,
      "badge": "👑",
    },
  ];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _getReasonLabel(BuildContext context, String id) {
    switch (id) {
      case "Sekolah":
        return "${context.t.goals.reasonSchool} 🏫";
      case "Hobi anime":
        return "${context.t.goals.reasonAnime} 📺";
      case "Kerja / kuliah":
        return "${context.t.goals.reasonWork} 💼";
      case "Travel Jepang":
        return "${context.t.goals.reasonTravel} ✈️";
      default:
        return "$id 🎉";
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = dailyGoals(context);
    final colors = context.hiKata;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: colors.backgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                // Top Progress Bar
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: 1.0,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.accentLight,
                          ),
                          minHeight: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Text(
                      "2/2",
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Header section
                FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.15),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: const Center(
                          child: Text("🎯", style: TextStyle(fontSize: 20)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.t.goals.title,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.t.goals.subtitle,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Main Content Card
                Expanded(
                  child: SlideTransition(
                    position: _slideAnim,
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.cardBackground,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Info Box
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("💡", style: TextStyle(fontSize: 18)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 12,
                                          color: colors.textPrimary,
                                          height: 1.4,
                                        ),
                                        children: [
                                          TextSpan(text: "${context.t.goals.greatChoice}\n"),
                                          TextSpan(
                                            text: _getReasonLabel(context, widget.reason),
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Subtitle
                            Text(
                              context.t.goals.dailyTargetQuestion,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Options List
                            Expanded(
                              child: ListView.builder(
                                physics: const BouncingScrollPhysics(),
                                itemCount: goals.length,
                                itemBuilder: (context, index) {
                                  final goal = goals[index];
                                  final isSelected = _selectedGoalIndex == index;
                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedGoalIndex = index;
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      margin: const EdgeInsets.only(bottom: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected ? AppColors.softMint.withValues(alpha: 0.3) : colors.cardBackground,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isSelected ? AppColors.primaryGreen : colors.divider,
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Text(goal["badge"]!, style: const TextStyle(fontSize: 20)),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  goal["name"]!,
                                                  style: TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: isSelected ? AppColors.primaryGreen : colors.textPrimary,
                                                  ),
                                                ),
                                                Text(
                                                  goal["desc"]!,
                                                  style: TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontSize: 10,
                                                    color: colors.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            goal["time"]!,
                                            style: TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: colors.textMuted,
                                            ),
                                          ),
                                          if (isSelected)
                                            Container(
                                              margin: const EdgeInsets.only(left: 8),
                                              padding: const EdgeInsets.all(4),
                                              decoration: const BoxDecoration(
                                                color: AppColors.primaryGreen,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.check_rounded,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Continue Button
                FadeTransition(
                  opacity: _fadeAnim,
                  child: TombolLanjut(
                    label: context.t.goals.startLearning,
                    onPressed: _selectedGoalIndex == -1 ? null : () async {
                      final navigator = Navigator.of(context);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('selected_reason', widget.reason);
                      await prefs.setInt('daily_goal_index', _selectedGoalIndex);
                      await prefs.setBool('has_completed_onboarding', true);
                      
                      if (widget.isUpdate) {
                        final reminderEnabled = prefs.getBool('reminder_enabled') ?? false;
                        if (reminderEnabled) {
                          final hour = prefs.getInt('reminder_hour') ?? 20;
                          final minute = prefs.getInt('reminder_minute') ?? 0;
                          await NotificationService.scheduleDailyReminder(
                            hour: hour,
                            minute: minute,
                          );
                        }
                        navigator.pop(); // returns to setting/profile
                      } else {
                        final currentUser = FirebaseAuth.instance.currentUser;
                        if (currentUser != null) {
                          navigator.pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const TataUtama()),
                            (route) => false,
                          );
                        } else {
                          navigator.pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

