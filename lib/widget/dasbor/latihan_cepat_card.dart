import 'dart:math';

import 'package:flutter/material.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/layar/kuis/layar_kuis.dart';
import 'package:ppkd_b6/layar/kuis/layar_kuis_kosakata.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/utilitas/animasi_rute.dart';

class LatihanCepatCard extends StatefulWidget {
  final List<String> learnedChars;

  const LatihanCepatCard({super.key, required this.learnedChars});

  @override
  State<LatihanCepatCard> createState() => _LatihanCepatCardState();
}

class _LatihanCepatCardState extends State<LatihanCepatCard>
    with SingleTickerProviderStateMixin {
  late ScrollController _scrollController;
  late List<String> _tickerChars;

  void _showModeBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _QuizModeSheet(learnedChars: widget.learnedChars),
    );
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _rebuildTicker(widget.learnedChars);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScroll());
  }

  @override
  void didUpdateWidget(covariant LatihanCepatCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Jika huruf yang dipelajari bertambah, refresh ticker
    if (oldWidget.learnedChars.length != widget.learnedChars.length) {
      _rebuildTicker(widget.learnedChars);
      // Restart animasi dari awal
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _startScroll());
    }
  }

  void _rebuildTicker(List<String> chars) {
    final shuffled = List<String>.from(chars)..shuffle(Random());
    setState(() {
      _tickerChars = [...shuffled, ...shuffled, ...shuffled];
    });
  }

  void _startScroll() async {
    if (!mounted || !_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    if (maxScroll <= 0) return;

    await _scrollController.animateTo(
      maxScroll,
      duration: Duration(milliseconds: (maxScroll * 18).toInt()),
      curve: Curves.linear,
    );

    if (mounted && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
      _startScroll();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => _showModeBottomSheet(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF1B3A2D), Color(0xFF1E4A35)]
                : const [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primaryGreen.withValues(alpha: isDark ? 0.3 : 0.2),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGreen.withValues(
                alpha: isDark ? 0.1 : 0.08,
              ),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.flash_on_rounded,
                    color: AppColors.primaryGreen,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t.home.quickPractice,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        context.t.home.quickPracticeSubtitle(
                          count: widget.learnedChars.length,
                        ),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          color: isDark
                              ? Colors.white60
                              : AppColors.primaryGreen.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    context.t.home.start,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Auto-scroll ticker
            SizedBox(
              height: 40,
              child: ListView.separated(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _tickerChars.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  return Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primaryGreen.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _tickerChars[i],
                        style: TextStyle(
                          fontSize: 18,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet pilihan mode quiz: Biasa vs Pendengaran
class _QuizModeSheet extends StatelessWidget {
  final List<String> learnedChars;

  const _QuizModeSheet({required this.learnedChars});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.hiKata;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: BoxDecoration(
        color: isDark ? colors.cardBackground : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? colors.divider : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Judul
          Text(
            context.t.home.quickPractice,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? colors.textPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.t.home.quickPracticeSubtitle(count: learnedChars.length),
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: isDark ? colors.textMuted : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 24),

          // Pilihan: Quiz Biasa
          _ModeOption(
            icon: Icons.quiz_rounded,
            title: context.t.quiz.quizMixed,
            subtitle: context.t.quiz.descQuizMixed,
            isDark: isDark,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                RuteAnimasiBawah(
                  page: QuizScreen(mode: 'mixed', learnedChars: learnedChars),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          // Pilihan: Quiz Pendengaran
          _ModeOption(
            icon: Icons.hearing_rounded,
            title: context.t.quiz.listeningQuizMixed,
            subtitle: context.t.quizIntro.readyListeningBody,
            isDark: isDark,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                RuteAnimasiBawah(
                  page: QuizScreen(
                    mode: 'mixed',
                    isListening: true,
                    learnedChars: learnedChars,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          // Pilihan: Kuis Kosakata
          _ModeOption(
            icon: Icons.sort_by_alpha_rounded,
            title: context.t.quiz.quizVocab,
            subtitle: context.t.quiz.descQuizVocab,
            isDark: isDark,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                RuteAnimasiBawah(
                  page: const VocabularyQuizScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;
  final VoidCallback onTap;

  const _ModeOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.hiKata;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : AppColors.primaryGreen.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.primaryGreen.withValues(alpha: isDark ? 0.3 : 0.2),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primaryGreen, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? colors.textPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: isDark ? colors.textMuted : AppColors.textMuted,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.primaryGreen,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
