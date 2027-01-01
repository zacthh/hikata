import 'package:flutter/material.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/layanan/layanan_progres.dart';
import 'package:ppkd_b6/layar/pembelajaran/layar_hiragana.dart';
import 'package:ppkd_b6/layar/pembelajaran/layar_katakana.dart';
import 'package:ppkd_b6/layar/pembelajaran/layar_panduan_aksara.dart';
import 'package:ppkd_b6/layar/pembelajaran/layar_tabel_pengenalan.dart';
import 'package:ppkd_b6/provider/provider_misi.dart';
import 'package:ppkd_b6/provider/provider_profil.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/utilitas/animasi_rute.dart';
import 'package:ppkd_b6/widget/belajar/kartu_panduan_huruf.dart';
import 'package:ppkd_b6/widget/dasbor/header_dasbor.dart';
import 'package:ppkd_b6/widget/dasbor/latihan_cepat_card.dart';
import 'package:ppkd_b6/widget/dasbor/misi_hari_ini_card.dart';
import 'package:provider/provider.dart';

class DasborBelajar extends StatefulWidget {
  const DasborBelajar({super.key});

  @override
  State<DasborBelajar> createState() => _DasborBelajarState();
}

class _DasborBelajarState extends State<DasborBelajar> {
  double _hiraganaProgress = 0.0;
  double _katakanaProgress = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MissionProvider>().loadMissions();
    });
  }



  Future<void> _loadProgress() async {
    final prog = await ProgressService.getProgress();
    if (mounted) {
      setState(() {
        _hiraganaProgress = prog.progressHiragana;
        _katakanaProgress = prog.progressKatakana;
        _isLoading = false;
      });
    }
  }

  // ─── UI Utama ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();

    if (_isLoading || profileProvider.isLoading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryGreen),
        ),
      );
    }

    final colors = context.hiKata;

    return Scaffold(
      backgroundColor: colors.cardBackground,
      body: Column(
        children: [
          HeaderDasbor(profile: profileProvider),
          Expanded(
            child: SingleChildScrollView(
              physics: BouncingScrollPhysics(),
              padding: const EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: 160,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (profileProvider.learnedCharacters.isNotEmpty) ...[
                    LatihanCepatCard(
                      learnedChars: profileProvider.learnedCharacters,
                    ),
                    SizedBox(height: 20),
                  ],
                   MisiHariIniWidget(
                      onMissionProgressChanged: () async {
                        await _loadProgress();
                        if (!context.mounted) return;
                        context.read<MissionProvider>().loadMissions();
                      },
                    ),
                    SizedBox(height: 20),

                    KartuPanduanHuruf(
                      onTap: () => _showPanduanOptions(context),
                    ),
                    SizedBox(height: 4),
                    _buildGridModul(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPanduanOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          decoration: BoxDecoration(
            color: context.hiKata.cardBackground,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: context.hiKata.divider,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Text(
                context.t.common.guideModeSelect,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.hiKata.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              _buildPanduanOption(
                context,
                icon: Icons.auto_stories_rounded,
                title: context.t.common.guideModeStepTitle,
                subtitle: context.t.common.guideModeStepDesc,
                color: AppColors.primaryGreen,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    RuteAnimasiBawah(page: LayarPanduanAksara()),
                  );
                },
              ),
              const SizedBox(height: 12),
              _buildPanduanOption(
                context,
                icon: Icons.grid_view_rounded,
                title: context.t.common.guideModeTableTitle,
                subtitle: context.t.common.guideModeTableDesc,
                color: Colors.blue,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    RuteAnimasiBawah(page: const LayarTabelPengenalan()),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPanduanOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: context.hiKata.divider, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: context.hiKata.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: context.hiKata.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.hiKata.textMuted),
          ],
        ),
      ),
    );
  }

  // ─── List Modul Kesamping ──────────────────────────────────────────────────
  Widget _buildGridModul(BuildContext context) {
    return SizedBox(
      height: 190, // Taller to accommodate the card contents
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: 160,
            child: _buildGridItem(
              title: 'Hiragana',
              badgeText: 'あ',
              progressPercent: _hiraganaProgress,
              accentColor: AppColors.primaryGreen,
              isLocked: false,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => LayarHiragana()),
                ).then((_) async {
                  await _loadProgress();
                  if (!context.mounted) return;
                  context.read<MissionProvider>().loadMissions();
                });
              },
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 160,
            child: _buildGridItem(
              title: 'Katakana',
              badgeText: 'ア',
              progressPercent: _katakanaProgress,
              accentColor: AppColors.primaryGreen,
              isLocked: _hiraganaProgress < 1.0,
              lockedMessage: context.t.quiz.unlockKatakana,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => LayarKatakana()),
                ).then((_) async {
                  await _loadProgress();
                  if (!context.mounted) return;
                  context.read<MissionProvider>().loadMissions();
                });
              },
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 160,
            child: _buildGridItem(
              title: context.t.home.kanji,
              badgeText: '漢',
              progressPercent: 0,
              accentColor: Colors.grey,
              isLocked: true,
              onTap: () {},
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 160,
            child: _buildGridItem(
              title: context.t.home.conversation,
              badgeText: '話',
              progressPercent: 0,
              accentColor: Colors.grey,
              isLocked: true,
              onTap: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridItem({
    required String title,
    required String badgeText,
    required double progressPercent,
    required Color accentColor,
    required bool isLocked,
    String? lockedMessage,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.hiKata;

    return GestureDetector(
      onTap: isLocked
          ? () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    lockedMessage ?? context.t.common.featureComingSoon,
                    style: const TextStyle(color: Colors.white),
                  ),
                  backgroundColor: Colors.grey.shade800,
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          : onTap,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark
              ? (isLocked ? colors.progressTrack : colors.cardBackground)
              : (isLocked ? Colors.grey.shade100 : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: isLocked
              ? Border.all(color: isDark ? colors.divider : Colors.transparent)
              : Border.all(
                  color: isDark
                      ? accentColor.withValues(alpha: 0.4)
                      : accentColor.withValues(alpha: 0.15),
                  width: 1.5,
                ),
          boxShadow: [
            if (!isLocked)
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isLocked
                    ? (isDark ? colors.divider : Colors.grey.shade200)
                    : accentColor.withValues(alpha: isDark ? 0.3 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isLocked
                    ? Icon(
                        Icons.lock_rounded,
                        color: isDark ? colors.textMuted : Colors.grey,
                        size: 24,
                      )
                    : Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
              ),
            ),
            SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isLocked
                    ? (isDark ? colors.textMuted : Colors.grey)
                    : (isDark ? colors.textPrimary : AppColors.textPrimary),
              ),
            ),
            if (!isLocked) ...[
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Progres',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: isDark ? colors.textMuted : Colors.grey.shade600,
                    ),
                  ),
                  Text(
                    '${(progressPercent * 100).toInt()}%',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progressPercent,
                  backgroundColor: isDark
                      ? colors.progressTrack
                      : Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  minHeight: 6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
