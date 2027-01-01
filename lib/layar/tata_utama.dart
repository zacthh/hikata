import 'package:flutter/material.dart';
import 'package:ppkd_b6/layar/layar_profil.dart';
import 'package:ppkd_b6/layar/layar_progres.dart';
import 'package:ppkd_b6/layar/pembelajaran/dasbor_belajar.dart';
import 'package:ppkd_b6/layar/kamus/layar_kamus.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/gen/strings.g.dart';

class TataUtama extends StatefulWidget {
  const TataUtama({super.key});
  @override
  State<TataUtama> createState() => StateTataUtama();
  static StateTataUtama? of(BuildContext context) {
    return context.findAncestorStateOfType<StateTataUtama>();
  }
}

class StateTataUtama extends State<TataUtama> {
  int _currentIndex = 0;
  void setTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  int get currentIndex => _currentIndex;

  @override
  Widget build(BuildContext context) {
    final colors = context.hiKata;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          DasborBelajar(),
          LayarKamus(),
          LayarProgres(),
          LayarProfil(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          height: 68,
          decoration: BoxDecoration(
            color: colors.navBarBackground,
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryGreen.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: Translations.of(context).common.navHome,
                index: 0,
                colors: colors,
              ),
              _buildNavItem(
                icon: Icons.menu_book_outlined,
                activeIcon: Icons.menu_book_rounded,
                label: Translations.of(context).common.navDictionary,
                index: 1,
                colors: colors,
              ),
              _buildNavItem(
                icon: Icons.bar_chart_outlined,
                activeIcon: Icons.bar_chart_rounded,
                label: Translations.of(context).common.navProgress,
                index: 2,
                colors: colors,
              ),
              _buildNavItem(
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: Translations.of(context).common.navProfile,
                index: 3,
                colors: colors,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
    required HiKataColors colors,
  }) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setTab(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 70,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? colors.softMint : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? AppColors.primaryGreen : colors.textMuted,
                size: 24,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 11,
                color: isSelected ? AppColors.primaryGreen : colors.textMuted,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
