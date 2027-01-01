import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ppkd_b6/layanan/firebase_data_service.dart';
import 'package:ppkd_b6/layanan/layanan_progres.dart';

import 'package:ppkd_b6/gen/strings.g.dart';

class ProfileProvider with ChangeNotifier {
  String avatar = '🐼';
  String? photoUrl;
  String userName = 'HI Kata Learner';
  String userEmail = '';
  String joinDate = 'Jan 2024';

  int currentStreak = 0;
  int bestStreak = 0;
  int totalQuizzes = 0;
  int overallHigh = 0;
  int hiraganaHigh = 0;
  int katakanaHigh = 0;
  int mixedHigh = 0;

  double progressHiragana = 0.0;
  double progressKatakana = 0.0;

  int scriptGuideLevel = 1;
  int missionXP = 0;
  List<String> learnedCharacters = [];
  List<String> unlockedAchievements = [];

  int xp = 0;
  int level = 1;

  bool isLoading = true;

  int get totalXP {
    return xp;
  }

  /// Returns a locale-aware rank name.
  /// Pass the current [AppLocale] from your widget using
  /// `LocaleSettings.currentLocale` or from context.
  String rankNameForLocale(AppLocale locale) {
    final tr = locale.translations;
    if (level < 3) {
      return 'Lv. $level ${tr.home.rankBeginner}';
    } else if (level < 5) {
      return 'Lv. $level ${tr.home.rankIntermediate}';
    } else {
      return 'Lv. $level ${tr.home.rankAdvanced}';
    }
  }

  /// Convenience getter using the currently active locale.
  String get rankName => rankNameForLocale(LocaleSettings.currentLocale);

  String get rankIcon {
    if (level < 3) return '🌱';
    if (level < 5) return '🌿';
    return '🌳';
  }

  Future<void> loadProfileData() async {
    isLoading = true;
    notifyListeners();

    final userId = await ProgressService.getActiveUserId();
    if (userId == null) {
      isLoading = false;
      notifyListeners();
      return;
    }

    final dbHelper = FirebaseDataService.instance;
    final user = await dbHelper.getUser(userId);
    final streak = await dbHelper.getStreak(userId);
    final stats = await dbHelper.getQuizStats(userId);
    final progress = await dbHelper.getProgress(userId);

    avatar = user?['avatar'] ?? '🐼';
    photoUrl = user?['photoUrl'];
    
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final String defaultName = LocaleSettings.currentLocale.translations.common.student;
    String dbName = user?['name'] as String? ?? '';
    
    if (dbName.isEmpty || dbName == 'Pengguna' || dbName == 'Student') {
      userName = firebaseUser?.displayName ?? defaultName;
    } else {
      userName = dbName;
    }
    
    userEmail = user?['email'] ?? '';

    final createdAt = user?['createdAt'];
    if (createdAt != null) {
      try {
        DateTime date;
        if (createdAt is Timestamp) {
          date = createdAt.toDate();
        } else if (createdAt is String) {
          date = DateTime.parse(createdAt);
        } else {
          throw Exception('Unknown date format');
        }
        
        final isEn = LocaleSettings.currentLocale == AppLocale.en;
        final months = isEn 
            ? ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']
            : ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
        joinDate = '${months[date.month - 1]} ${date.year}';
      } catch (_) {
        joinDate = 'Jan 2026';
      }
    } else {
      joinDate = 'Jan 2026';
    }

    currentStreak = (streak?['current_streak'] as int?) ?? 0;
    bestStreak = (streak?['best_streak'] as int?) ?? 0;

    totalQuizzes = stats['total_completed'] ?? 0;
    overallHigh = stats['overall_high'] ?? 0;
    hiraganaHigh = stats['hiragana_high'] ?? 0;
    katakanaHigh = stats['katakana_high'] ?? 0;
    mixedHigh = stats['mixed_high'] ?? 0;

    progressHiragana = (progress?['hiragana_percent'] as num?)?.toDouble() ?? 0.0;
    progressKatakana = (progress?['katakana_percent'] as num?)?.toDouble() ?? 0.0;
    scriptGuideLevel = (progress?['script_guide_level'] as int?) ?? 1;
    xp = (progress?['xp'] as int?) ?? 0;
    level = (progress?['level'] as int?) ?? 1;

    missionXP = await dbHelper.getTotalMissionXP(userId);
    learnedCharacters = await dbHelper.getLearnedCharacters(userId);
    unlockedAchievements = await dbHelper.getUnlockedAchievements(userId);

    await _checkAchievementsUnlock(userId);

    isLoading = false;
    notifyListeners();
  }

  Future<void> _checkAchievementsUnlock(String userId) async {
    final List<Map<String, dynamic>> badges = [
      {'id': 'badge_pemula', 'reqXp': 0},
      {'id': 'badge_pelajar', 'reqXp': 100},
      {'id': 'badge_terampil', 'reqXp': 300},
      {'id': 'badge_ahli', 'reqXp': 800},
      {'id': 'badge_master', 'reqXp': 2000},
    ];

    bool newlyUnlocked = false;
    for (var badge in badges) {
      if (xp >= (badge['reqXp'] as int) && !unlockedAchievements.contains(badge['id'])) {
        await FirebaseDataService.instance.unlockAchievement(userId, badge['id'] as String);
        unlockedAchievements.add(badge['id'] as String);
        newlyUnlocked = true;
      }
    }
    
    if (newlyUnlocked) {
      notifyListeners();
    }
  }

  Future<void> updateAvatar(String newAvatar) async {
    final userId = await ProgressService.getActiveUserId();
    if (userId != null) {
      await FirebaseDataService.instance.updateAvatar(userId, newAvatar);
      avatar = newAvatar;
      notifyListeners();
    }
  }

  Future<bool> updateName(String newName) async {
    final userId = await ProgressService.getActiveUserId();
    if (userId == null) return false;

    await FirebaseDataService.instance.updateName(userId, newName);
    userName = newName;
    try {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(newName);
    } catch (e) {
      debugPrint('Error updating FirebaseAuth displayName: $e');
    }
    notifyListeners();
    return true;
  }

  Future<void> refresh() async {
    await loadProfileData();
  }

  Future<void> markCharacterLearned(String char) async {
    if (learnedCharacters.contains(char)) return;
    // Delegate to ProgressService so this path matches the flashcard/group path:
    // it inserts the char AND recalculates hiragana/katakana percent AND awards
    // +5 XP (only on a genuinely new character). Previously this wrote straight
    // to the DB and skipped both, so progress differed depending on which screen
    // marked the character.
    await ProgressService.markCharacterAsLearned(char);
    learnedCharacters.add(char);
    notifyListeners();
  }


  Future<void> completeScriptGuide(int index) async {
    // index is 0-based. So index 0 corresponds to level 1.
    if (index != scriptGuideLevel - 1) return;

    final userId = await ProgressService.getActiveUserId();
    if (userId == null) return;

    // Only advance in-memory state after we know the user is valid, so a null
    // userId can't leave scriptGuideLevel permanently ahead of the DB.
    final nextLevel = scriptGuideLevel + 1;
    await FirebaseDataService.instance.updateScriptGuideLevel(userId, nextLevel);
    await FirebaseDataService.instance.addXp(userId, 20);
    // loadProfileData() reloads scriptGuideLevel/xp/level from DB and notifies.
    await loadProfileData();
  }

  Future<bool> updateProfilePicture(File imageFile) async {
    final userId = await ProgressService.getActiveUserId();
    if (userId == null) return false;

    final dbHelper = FirebaseDataService.instance;
    final downloadUrl = await dbHelper.uploadProfilePicture(userId, imageFile);

    if (downloadUrl != null) {
      photoUrl = downloadUrl;
      try {
        await FirebaseAuth.instance.currentUser?.updatePhotoURL(downloadUrl);
      } catch (e) {
        debugPrint('Error updating FirebaseAuth photoUrl: $e');
      }
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Resets all in-memory profile state to defaults. Call on logout / account
  /// deletion so the next user never sees the previous user's data.
  void clear() {
    avatar = '🐼';
    userName = 'HI Kata Learner';
    userEmail = '';
    learnedCharacters = [];

    joinDate = 'Jan 2026';
    currentStreak = 0;
    bestStreak = 0;
    totalQuizzes = 0;
    overallHigh = 0;
    hiraganaHigh = 0;
    katakanaHigh = 0;
    mixedHigh = 0;
    progressHiragana = 0.0;
    progressKatakana = 0.0;
    scriptGuideLevel = 1;
    missionXP = 0;
    xp = 0;
    level = 1;
    isLoading = false;
    notifyListeners();
  }
}
