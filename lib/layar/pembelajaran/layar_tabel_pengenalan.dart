import 'package:flutter/material.dart';
import 'package:ppkd_b6/data/data_hiragana.dart';
import 'package:ppkd_b6/data/data_katakana.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/model/model_karakter.dart';
import 'package:ppkd_b6/layanan/layanan_pelafalan.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';

class LayarTabelPengenalan extends StatefulWidget {
  const LayarTabelPengenalan({super.key});

  @override
  State<LayarTabelPengenalan> createState() => _LayarTabelPengenalanState();
}

class _LayarTabelPengenalanState extends State<LayarTabelPengenalan>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _playAudio(String character) {
    PronunciationService.speak(character);
  }

  Widget _buildCharacterGrid(List<CharacterGroup> groups) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];

        // Handling special grids (YA-YU-YO and WA-WO-N)
        List<JapaneseCharacter?> gridItems = [];
        if (group.groupName.contains('YA-YU-YO') &&
            group.characters.length == 3) {
          gridItems = [
            group.characters[0], // YA
            null,
            group.characters[1], // YU
            null,
            group.characters[2], // YO
          ];
        } else if (group.groupName.contains('WA-WO-N') &&
            group.characters.length == 3) {
          gridItems = [
            group.characters[0], // WA
            null,
            null,
            null,
            group.characters[1], // WO
            group.characters[2], // N
          ];
        } else {
          gridItems = List<JapaneseCharacter?>.from(group.characters);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 12, top: 16),
              child: Text(
                group.groupName,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                childAspectRatio: 0.85,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: gridItems.length,
              itemBuilder: (context, i) {
                final char = gridItems[i];
                if (char == null) {
                  return const SizedBox(); // Empty space
                }
                return Container(
                  decoration: BoxDecoration(
                    color: context.hiKata.cardBackground,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _playAudio(char.character),
                      borderRadius: BorderRadius.circular(14),
                      splashColor: AppColors.primaryGreen.withValues(
                        alpha: 0.2,
                      ),
                      highlightColor: AppColors.primaryGreen.withValues(
                        alpha: 0.1,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            char.character,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: context.hiKata.textPrimary,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              char.romaji,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: context.hiKata.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Custom App Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      context.t.common.introTablesTitle,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // Custom TabBar
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorPadding: const EdgeInsets.all(4),
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: context.hiKata.tabIndicator,
                  ),
                  labelColor: context.hiKata.textPrimary,
                  unselectedLabelColor: Colors.white,
                  labelStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  tabs: const [
                    Tab(text: 'Hiragana'),
                    Tab(text: 'Katakana'),
                  ],
                ),
              ),

              // TabBarView
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildCharacterGrid(HiraganaData.groups),
                    _buildCharacterGrid(KatakanaData.groups),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
