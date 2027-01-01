import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:ppkd_b6/data/data_kosakata.dart';
import 'package:ppkd_b6/model/kosakata.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/gen/strings.g.dart';

class LayarKamus extends StatefulWidget {
  const LayarKamus({super.key});

  @override
  State<LayarKamus> createState() => _LayarKamusState();
}

class _LayarKamusState extends State<LayarKamus> {
  final FlutterTts _flutterTts = FlutterTts();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  @override
  void initState() {
    super.initState();
    _initTts();
  }
  
  Future<void> _initTts() async {
    await _flutterTts.setLanguage("ja-JP");
    await _flutterTts.setSpeechRate(0.5); // Slower rate for clear pronunciation
    await _flutterTts.setVolume(1.0);
  }
  
  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }
  
  @override
  void dispose() {
    _flutterTts.stop();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.hiKata;
    
    // Get full list and filter based on search
    final List<Kosakata> allData = DataKosakata.getDaftar(context);
    final List<Kosakata> filteredData = _searchQuery.isEmpty 
        ? allData 
        : allData.where((kata) {
            return kata.jepang.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                   kata.romaji.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                   kata.arti.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();
    
    // Kelompokkan data berdasarkan kategori
    final Map<String, List<Kosakata>> groupedData = {};
    for (var kata in filteredData) {
      if (!groupedData.containsKey(kata.kategori)) {
        groupedData[kata.kategori] = [];
      }
      groupedData[kata.kategori]!.add(kata);
    }

    return Scaffold(
      backgroundColor: colors.cardBackground,
      appBar: AppBar(
        backgroundColor: colors.cardBackground,
        elevation: 0,
        title: Text(
          context.t.common.dictionaryTitle,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              style: TextStyle(color: colors.textPrimary, fontFamily: 'Poppins'),
              decoration: InputDecoration(
                hintText: context.t.common.searchDictionary,
                hintStyle: TextStyle(color: colors.textMuted),
                prefixIcon: Icon(Icons.search, color: colors.textMuted),
                suffixIcon: _searchQuery.isNotEmpty 
                  ? IconButton(
                      icon: Icon(Icons.clear, color: colors.textMuted),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    )
                  : null,
                filled: true,
                fillColor: colors.fieldFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          
          // List
          Expanded(
            child: groupedData.isEmpty
              ? Center(
                  child: Text(
                    context.t.common.noResults,
                    style: TextStyle(color: colors.textMuted, fontFamily: 'Poppins', fontSize: 16),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(left: 20, right: 20, top: 10, bottom: 100),
                  itemCount: groupedData.length,
                  itemBuilder: (context, index) {
                    final kategori = groupedData.keys.elementAt(index);
                    final listKata = groupedData[kategori]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            kategori,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 140,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: listKata.length,
                            clipBehavior: Clip.none,
                            itemBuilder: (context, idx) {
                              final kata = listKata[idx];
                              return Container(
                                width: 280, // Fixed width for the horizontal card
                                margin: const EdgeInsets.only(right: 16, bottom: 4),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colors.fieldFill,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: colors.divider.withValues(alpha: 0.5)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.02),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            kata.jepang,
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                              color: colors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            kata.romaji,
                                            style: TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 14,
                                              fontStyle: FontStyle.italic,
                                              color: colors.textMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryGreen.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              kata.arti,
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryGreen,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.volume_up_rounded, color: AppColors.primaryGreen, size: 28),
                                      onPressed: () => _speak(kata.jepang),
                                      tooltip: 'Dengarkan',
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}
