import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class FirebaseDataService {
  FirebaseDataService._privateConstructor();
  static final FirebaseDataService instance =
      FirebaseDataService._privateConstructor();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==========================================
  // PROFILE & PROGRESS (Stored in users collection)
  // ==========================================

  Future<Map<String, dynamic>?> getUser(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data();
      }
    } catch (e) {
      debugPrint('Error getting user: $e');
    }
    return null;
  }

  Future<void> updateAvatar(String uid, String avatarUrl) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'avatar': avatarUrl,
      });
    } catch (e) {
      debugPrint('Error updating avatar: $e');
    }
  }

  Future<void> updateName(String uid, String newName) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'name': newName,
      });
    } catch (e) {
      debugPrint('Error updating name: $e');
    }
  }

  Future<String?> uploadProfilePicture(String uid, File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64String = base64Encode(bytes);
      final dataUrl = 'data:image/jpeg;base64,$base64String';

      // Update firestore photoUrl with Base64 string directly
      await _firestore.collection('users').doc(uid).update({
        'photoUrl': dataUrl,
      });

      return dataUrl;
    } catch (e) {
      debugPrint('Error uploading profile picture as base64: $e');
      return null;
    }
  }

  Future<bool> deleteUser(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).delete();
      return true;
    } catch (e) {
      debugPrint('Error deleting user: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getProgress(String uid) async {
    return await getUser(uid); // Progress is stored in the user document
  }

  Future<List<Map<String, dynamic>>> getTopUsersByXp({int limit = 50}) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .orderBy('xp', descending: true)
          .limit(limit)
          .get();
      return querySnapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      debugPrint('Error getting top users: $e');
      return [];
    }
  }

  Future<void> addXp(String uid, int xpToAdd) async {
    try {
      final userDocRef = _firestore.collection('users').doc(uid);
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(userDocRef);
        if (!snapshot.exists) return;

        final currentXp = (snapshot.data()?['xp'] as int?) ?? 0;
        final currentLevel = (snapshot.data()?['level'] as int?) ?? 1;

        final newXp = currentXp + xpToAdd;
        int newLevel = currentLevel;

        while (newXp >= newLevel * 100) {
          newLevel++;
        }

        transaction.update(userDocRef, {
          'xp': newXp,
          'level': newLevel,
          'updated_at': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      debugPrint('Error adding XP: $e');
    }
  }

  Future<void> updateProgress(
    String uid,
    double hiraganaPercent,
    double katakanaPercent,
    int hiraganaLevel,
    int katakanaLevel,
  ) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'hiragana_percent': hiraganaPercent,
        'katakana_percent': katakanaPercent,
        'hiragana_level': hiraganaLevel,
        'katakana_level': katakanaLevel,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating progress: $e');
    }
  }

  Future<void> updateScriptGuideLevel(String uid, int newLevel) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'script_guide_level': newLevel,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating script guide level: $e');
    }
  }

  // ==========================================
  // QUIZ HISTORY & STATS
  // ==========================================

  Future<void> insertQuizHistory(
    String uid,
    String quizType,
    int score,
    int total,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('quiz_history')
          .add({
            'quiz_type': quizType,
            'score': score,
            'total': total,
            'created_at': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('Error inserting quiz history: $e');
    }
  }

  Future<Map<String, int>> getQuizStats(String uid) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('quiz_history')
          .get();

      int totalCompleted = querySnapshot.docs.length;
      int hiraganaHigh = 0;
      int katakanaHigh = 0;
      int mixedHigh = 0;
      int overallHigh = 0;

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final score = (data['score'] as num?)?.toInt() ?? 0;
        final type = data['quiz_type'] as String?;

        if (score > overallHigh) overallHigh = score;
        if (type == 'hiragana' && score > hiraganaHigh) hiraganaHigh = score;
        if (type == 'katakana' && score > katakanaHigh) katakanaHigh = score;
        if (type == 'mixed' && score > mixedHigh) mixedHigh = score;
      }

      return {
        'total_completed': totalCompleted,
        'hiragana_high': hiraganaHigh,
        'katakana_high': katakanaHigh,
        'mixed_high': mixedHigh,
        'overall_high': overallHigh,
      };
    } catch (e) {
      debugPrint('Error getting quiz stats: $e');
      return {
        'total_completed': 0,
        'hiragana_high': 0,
        'katakana_high': 0,
        'mixed_high': 0,
        'overall_high': 0,
      };
    }
  }

  Future<List<Map<String, dynamic>>> getQuizHistory(String uid) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('quiz_history')
          .orderBy('created_at', descending: true)
          .get();
      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        if (data['created_at'] is Timestamp) {
          data['created_at'] = (data['created_at'] as Timestamp)
              .toDate()
              .toIso8601String();
        }
        return data;
      }).toList();
    } catch (e) {
      debugPrint('Error getting quiz history: $e');
      return [];
    }
  }

  // ==========================================
  // STREAK HELPER METHODS
  // ==========================================

  Future<Map<String, dynamic>?> getStreak(String uid) async {
    return await getUser(uid);
  }

  Future<void> updateStreak(
    String uid,
    String lastStudyDate,
    int currentStreak,
    int bestStreak,
  ) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'last_study_date': lastStudyDate,
        'current_streak': currentStreak,
        'best_streak': bestStreak,
      });
    } catch (e) {
      debugPrint('Error updating streak: $e');
    }
  }

  // ==========================================
  // LEARNED CHARACTERS
  // ==========================================

  Future<int> markCharacterAsLearned(String uid, String character) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(uid)
          .collection('learned_characters')
          .doc(character);
      final docSnapshot = await docRef.get();

      if (!docSnapshot.exists) {
        await docRef.set({
          'character': character,
          'created_at': FieldValue.serverTimestamp(),
          'created_at_str': DateTime.now().toIso8601String(),
        });
        return 1; // Success
      }
      return -1; // Already learned
    } catch (e) {
      debugPrint('Error marking character as learned: $e');
      return -1;
    }
  }

  Future<List<String>> getLearnedCharacters(String uid) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('learned_characters')
          .get();
      return querySnapshot.docs
          .map((doc) => doc.data()['character'] as String)
          .toList();
    } catch (e) {
      debugPrint('Error getting learned characters: $e');
      return [];
    }
  }

  Future<bool> isCharacterLearned(String uid, String character) async {
    try {
      final docSnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('learned_characters')
          .doc(character)
          .get();
      return docSnapshot.exists;
    } catch (e) {
      debugPrint('Error checking character learned: $e');
      return false;
    }
  }

  Future<bool> hasLearnedCharacterOn(String uid, String dateStr) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('learned_characters')
          .where('created_at_str', isGreaterThanOrEqualTo: '$dateStr-00:00:00')
          .where('created_at_str', isLessThanOrEqualTo: '$dateStr-23:59:59')
          .get();
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking character learned on date: $e');
      return false;
    }
  }

  // ==========================================
  // DAILY MISSIONS HELPER METHODS
  // ==========================================

  Future<int> claimMission(
    String uid,
    String date,
    String missionType,
    int xpReward,
  ) async {
    try {
      final docId = '${date}_$missionType';
      final docRef = _firestore
          .collection('users')
          .doc(uid)
          .collection('claimed_missions')
          .doc(docId);
      final docSnapshot = await docRef.get();

      if (!docSnapshot.exists) {
        await docRef.set({
          'date': date,
          'mission_type': missionType,
          'xp_reward': xpReward,
          'created_at': FieldValue.serverTimestamp(),
        });

        // Auto add XP
        await addXp(uid, xpReward);
        return 1; // Claimed successfully
      }
      return -1; // Already claimed
    } catch (e) {
      debugPrint('Error claiming mission: $e');
      return -1;
    }
  }

  Future<List<String>> getClaimedMissions(String uid, String date) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('claimed_missions')
          .where('date', isEqualTo: date)
          .get();
      return querySnapshot.docs
          .map((doc) => doc.data()['mission_type'] as String)
          .toList();
    } catch (e) {
      debugPrint('Error getting claimed missions: $e');
      return [];
    }
  }

  Future<int> getTotalMissionXP(String uid) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('claimed_missions')
          .get();
      int total = 0;
      for (var doc in querySnapshot.docs) {
        total += (doc.data()['xp_reward'] as num?)?.toInt() ?? 0;
      }
      return total;
    } catch (e) {
      debugPrint('Error getting total mission XP: $e');
      return 0;
    }
  }

  // ==========================================
  // SRS (Spaced Repetition System)
  // ==========================================

  Future<void> updateSrsStat(
    String uid,
    String character,
    bool isCorrect,
  ) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(uid)
          .collection('srs_stats')
          .doc(character);

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);

        if (!snapshot.exists) {
          transaction.set(docRef, {
            'character': character,
            'correct_count': isCorrect ? 1 : 0,
            'wrong_count': isCorrect ? 0 : 1,
            'last_reviewed': FieldValue.serverTimestamp(),
          });
        } else {
          final data = snapshot.data()!;
          final correct = (data['correct_count'] as int?) ?? 0;
          final wrong = (data['wrong_count'] as int?) ?? 0;

          transaction.update(docRef, {
            'correct_count': isCorrect ? correct + 1 : correct,
            'wrong_count': isCorrect ? wrong : wrong + 1,
            'last_reviewed': FieldValue.serverTimestamp(),
          });
        }
      });
    } catch (e) {
      debugPrint('Error updating SRS stats: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getSrsStats(String uid) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('srs_stats')
          .get();
      return querySnapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      debugPrint('Error getting SRS stats: $e');
      return [];
    }
  }

  // ACHIEVEMENTS
  // ==========================================

  Future<void> unlockAchievement(String uid, String achievementId) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(uid)
          .collection('achievements')
          .doc(achievementId);
      final snapshot = await docRef.get();

      if (!snapshot.exists) {
        await docRef.set({
          'id': achievementId,
          'unlocked_at': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error unlocking achievement: $e');
    }
  }

  Future<List<String>> getUnlockedAchievements(String uid) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('achievements')
          .get();
      return querySnapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      debugPrint('Error getting unlocked achievements: $e');
      return [];
    }
  }
}
