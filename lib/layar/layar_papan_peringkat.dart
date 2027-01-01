import 'package:flutter/material.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/layanan/firebase_data_service.dart';
import 'package:ppkd_b6/layanan/layanan_progres.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';

class LayarPapanPeringkat extends StatefulWidget {
  const LayarPapanPeringkat({super.key});

  @override
  State<LayarPapanPeringkat> createState() => _LayarPapanPeringkatState();
}

class _LayarPapanPeringkatState extends State<LayarPapanPeringkat> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _topUsers = [];
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    setState(() => _isLoading = true);
    final userId = await ProgressService.getActiveUserId();
    final users = await FirebaseDataService.instance.getTopUsersByXp();

    if (mounted) {
      setState(() {
        _topUsers = users;
        _currentUserId = userId;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.hiKata;

    return Scaffold(
      backgroundColor: colors.cardBackground,
      appBar: AppBar(
        backgroundColor: colors.cardBackground,
        elevation: 0,
        title: Text(
          context.t.common.leaderboardTitle,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _topUsers.isEmpty
          ? _buildEmptyState(colors)
          : _buildLeaderboardList(colors),
    );
  }

  Widget _buildEmptyState(HiKataColors colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events_rounded, size: 80, color: colors.divider),
          const SizedBox(height: 16),
          Text(
            context.t.common.leaderboardNoData,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardList(HiKataColors colors) {
    return RefreshIndicator(
      onRefresh: _loadLeaderboard,
      color: AppColors.primaryGreen,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        itemCount: _topUsers.length,
        itemBuilder: (context, index) {
          final user = _topUsers[index];
          final bool isCurrentUser =
              user['id'] == _currentUserId ||
              user['email'] ==
                  _currentUserId; // id atau email bergantung pada simpanan

          return _buildLeaderboardTile(
            user: user,
            rank: index + 1,
            isCurrentUser: isCurrentUser,
            colors: colors,
          );
        },
      ),
    );
  }

  Widget _buildLeaderboardTile({
    required Map<String, dynamic> user,
    required int rank,
    required bool isCurrentUser,
    required HiKataColors colors,
  }) {
    final name = (user['nama'] as String?) ?? context.t.common.leaderboardUser;
    final xp = (user['xp'] as int?) ?? 0;
    final level = (user['level'] as int?) ?? 1;
    final avatar = (user['avatar'] as String?) ?? '🐼';

    Color rankColor;
    Widget rankWidget;

    if (rank == 1) {
      rankColor = const Color(0xFFFFD700); // Emas
      rankWidget = const Icon(
        Icons.emoji_events_rounded,
        color: Color(0xFFFFD700),
        size: 28,
      );
    } else if (rank == 2) {
      rankColor = const Color(0xFFC0C0C0); // Perak
      rankWidget = const Icon(
        Icons.emoji_events_rounded,
        color: Color(0xFFC0C0C0),
        size: 28,
      );
    } else if (rank == 3) {
      rankColor = const Color(0xFFCD7F32); // Perunggu
      rankWidget = const Icon(
        Icons.emoji_events_rounded,
        color: Color(0xFFCD7F32),
        size: 28,
      );
    } else {
      rankColor = colors.textMuted;
      rankWidget = Text(
        '#$rank',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: rankColor,
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? AppColors.primaryGreen.withValues(alpha: 0.1)
            : colors.fieldFill,
        borderRadius: BorderRadius.circular(16),
        border: isCurrentUser
            ? Border.all(color: AppColors.primaryGreen, width: 2)
            : Border.all(color: colors.divider),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: SizedBox(width: 50, child: Center(child: rankWidget)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: colors.cardBackground,
              child: Text(avatar, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Level $level',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colors.softMint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$xp XP',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.bold,
              color: AppColors.primaryGreen,
            ),
          ),
        ),
      ),
    );
  }
}
