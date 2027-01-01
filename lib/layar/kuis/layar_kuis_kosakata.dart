import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ppkd_b6/data/data_kosakata.dart';
import 'package:ppkd_b6/layanan/layanan_audio.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/layar/kuis/layar_hasil_kuis.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';


class VocabularyQuizScreen extends StatefulWidget {
  const VocabularyQuizScreen({super.key});

  @override
  State<VocabularyQuizScreen> createState() => _VocabularyQuizScreenState();
}

class _VocabularyQuizScreenState extends State<VocabularyQuizScreen>
    with TickerProviderStateMixin {
  late List<VocabQuestion> _questions;
  int _currentIndex = 0;
  int _score = 0;
  int? _selectedOption;
  bool _answered = false;
  final Stopwatch _stopwatch = Stopwatch();

  late AnimationController _cardAnim;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;

  @override
  void initState() {
    super.initState();
    _generateQuestions();

    _cardAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _cardFade = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _cardAnim, curve: Curves.easeOut));
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _cardAnim, curve: Curves.easeOutCubic));

    _cardAnim.forward();
    _stopwatch.start();
  }

  void _generateQuestions() {
    final allVocab = DataKosakata.getDaftar(context);
    allVocab.shuffle();
    final selectedVocab = allVocab.take(10).toList();

    _questions = selectedVocab.map((vocab) {
      final isJpToArti = math.Random().nextBool();

      final String question = isJpToArti ? vocab.jepang : vocab.arti;
      final String correctAnswer = isJpToArti ? vocab.arti : vocab.jepang;

      // Select 3 wrong options
      final wrongVocabList =
          allVocab.where((v) => v.jepang != vocab.jepang).toList()..shuffle();
      final wrongOptions = wrongVocabList
          .take(3)
          .map((v) => isJpToArti ? v.arti : v.jepang)
          .toList();

      final options = [correctAnswer, ...wrongOptions];
      options.shuffle();

      return VocabQuestion(
        questionText: question,
        correctAnswer: correctAnswer,
        options: options,
      );
    }).toList();
  }

  void _onOptionSelected(int index) {
    if (_answered) return;

    final isCorrect = _questions[_currentIndex].options[index] ==
        _questions[_currentIndex].correctAnswer;

    HapticFeedback.heavyImpact();
    if (isCorrect) {
      AudioService.playAudio('audio/correct.wav');
    } else {
      AudioService.playAudio('audio/wrong.wav');
    }

    setState(() {
      _selectedOption = index;
      _answered = true;
      if (isCorrect) {
        _score++;
      }
    });

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      if (_currentIndex < _questions.length - 1) {
        _cardAnim.reverse().then((_) {
          if (mounted) {
            setState(() {
              _currentIndex++;
              _selectedOption = null;
              _answered = false;
            });
            _cardAnim.forward();
          }
        });
      } else {
        _finishQuiz();
      }
    });
  }

  void _finishQuiz() {
    _stopwatch.stop();
    final timeTaken = _stopwatch.elapsed.inSeconds;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QuizResultScreen(
          score: _score,
          total: _questions.length,
          mode: 'vocab',
          levelIndex: null,
          durationSeconds: timeTaken,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cardAnim.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.hiKata;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_questions.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final currentQ = _questions[_currentIndex];

    return Container(
      decoration: BoxDecoration(gradient: colors.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.close_rounded, color: colors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: SizedBox(
            height: 12,
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: (_currentIndex + 1) / _questions.length,
                  backgroundColor: isDark ? Colors.white12 : AppColors.softMint,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primaryGreen,
                  ),
                  minHeight: 8,
                ),
              ),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 24),
              child: Center(
                child: Text(
                  '${_currentIndex + 1} / ${_questions.length}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Column(
              children: [
                const SizedBox(height: 8),
                FadeTransition(
                  opacity: _cardFade,
                  child: SlideTransition(
                    position: _cardSlide,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isDark ? colors.cardBackground : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: colors.divider.withValues(alpha: 0.5),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryGreen.withValues(
                              alpha: isDark ? 0.05 : 0.08,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            context.t.quiz.chooseTranslation,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              color: colors.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            currentQ.questionText,
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: colors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: currentQ.options.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final option = currentQ.options[index];
                      final isSelected = _selectedOption == index;
                      final isCorrect = option == currentQ.correctAnswer;

                      Color btnColor = isDark
                          ? colors.cardBackground
                          : Colors.white;
                      Color textColor = colors.textPrimary;
                      Color borderColor = colors.divider;

                      if (_answered) {
                        if (isCorrect) {
                          btnColor = AppColors.primaryGreen;
                          textColor = Colors.white;
                          borderColor = AppColors.primaryGreen;
                        } else if (isSelected && !isCorrect) {
                          btnColor = const Color(0xFFE53935);
                          textColor = Colors.white;
                          borderColor = const Color(0xFFE53935);
                        }
                      } else if (isSelected) {
                        btnColor = AppColors.softMint;
                        borderColor = AppColors.primaryGreen;
                      }

                      return FadeTransition(
                        opacity: _cardFade,
                        child: SlideTransition(
                          position: _cardSlide,
                          child: GestureDetector(
                            onTap: () => _onOptionSelected(index),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 20,
                                horizontal: 24,
                              ),
                              decoration: BoxDecoration(
                                color: btnColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: borderColor,
                                  width: 2,
                                ),
                                boxShadow: _answered && isCorrect
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primaryGreen
                                              .withValues(alpha: 0.3),
                                          blurRadius: 15,
                                          offset: const Offset(0, 5),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                option,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: textColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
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
        ),
      ),
    );
  }
}

class VocabQuestion {
  final String questionText;
  final String correctAnswer;
  final List<String> options;

  VocabQuestion({
    required this.questionText,
    required this.correctAnswer,
    required this.options,
  });
}
