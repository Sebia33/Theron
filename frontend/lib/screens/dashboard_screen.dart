import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/game_provider.dart';
import '../providers/progress_provider.dart';
import '../models/game_model.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(gameProvider.notifier).loadGames(limit: 5);
      ref.read(progressProvider.notifier).loadSnapshot();
    });
  }

  Future<void> _showLichessImportDialog() async {
    final controller = TextEditingController();
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Import from Lichess',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Lichess username',
            hintStyle: TextStyle(color: AppColors.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final error = await ref
                  .read(gameProvider.notifier)
                  .importLichess(controller.text.trim());
              if (error != null && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(error), backgroundColor: AppColors.error),
                );
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  Future<void> _showPgnUploadDialog() async {
    final controller = TextEditingController();
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Upload PGN',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: AppColors.textPrimary),
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Paste PGN here...',
            hintStyle: TextStyle(color: AppColors.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final error = await ref
                  .read(gameProvider.notifier)
                  .importPgn(controller.text.trim());
              if (error != null && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(error), backgroundColor: AppColors.error),
                );
              }
            },
            child: const Text('Upload'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final gamesState = ref.watch(gameProvider);
    final progressState = ref.watch(progressProvider);

    final user = authState.valueOrNull;
    final progress = progressState.valueOrNull;
    final games = gamesState.valueOrNull ?? [];

    final accuracy = progress?.averageAccuracy ?? 0.0;
    final totalGames = progress?.totalGames ?? 0;
    final streak = 0; // streak not yet in API

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(gameProvider.notifier).loadGames(limit: 5);
        await ref.read(progressProvider.notifier).loadSnapshot();
      },
      color: AppColors.gold,
      backgroundColor: AppColors.surface,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(context, user?.displayName ?? 'Champion'),
            const SizedBox(height: 24),
            _buildStatsRow(context, accuracy, totalGames, streak),
            const SizedBox(height: 24),
            _buildQuickActions(context),
            const SizedBox(height: 24),
            _buildRecentGamesSection(context, games, gamesState.isLoading),
            const SizedBox(height: 24),
            _buildPerformanceCard(context, progress),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(BuildContext context, String name) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.goldGradient,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.wb_sunny_outlined,
                color: AppColors.deepBlack,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Good Morning, $name!',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.deepBlack,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Ready to analyze your games and improve your play?',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepBlack.withOpacity(0.8),
                ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showPgnUploadDialog,
            icon: const Icon(Icons.add, color: AppColors.gold),
            label: const Text(
              'Import New Game',
              style: TextStyle(color: AppColors.gold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.deepBlack,
              foregroundColor: AppColors.gold,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(
      BuildContext context, double accuracy, int totalGames, int streak) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context,
            icon: Icons.analytics,
            label: 'Accuracy',
            value: '${accuracy.toStringAsFixed(0)}%',
            color: AppColors.neonBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            icon: Icons.emoji_events,
            label: 'Games',
            value: '$totalGames',
            color: AppColors.gold,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            context,
            icon: Icons.local_fire_department,
            label: 'Streak',
            value: '$streak',
            color: AppColors.error,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                context,
                icon: Icons.cloud_download,
                label: 'Lichess Import',
                onTap: _showLichessImportDialog,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                context,
                icon: Icons.upload_file,
                label: 'Upload PGN',
                onTap: _showPgnUploadDialog,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.neonBlue, size: 32),
            const SizedBox(height: 12),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentGamesSection(
      BuildContext context, List<GameModel> games, bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Games',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            TextButton(
              onPressed: () {},
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (isLoading && games.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          )
        else if (games.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: Text(
                'No games yet. Import your first game!',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: games.length,
            itemBuilder: (context, index) {
              return _buildGameCard(context, games[index]);
            },
          ),
      ],
    );
  }

  Widget _buildGameCard(BuildContext context, GameModel game) {
    final result = game.metadata.result;
    Color resultColor;
    String resultText;
    IconData resultIcon;

    if (result == '1-0') {
      resultColor = AppColors.success;
      resultText = 'Win';
      resultIcon = Icons.trending_up;
    } else if (result == '0-1') {
      resultColor = AppColors.error;
      resultText = 'Loss';
      resultIcon = Icons.trending_down;
    } else {
      resultColor = AppColors.warning;
      resultText = 'Draw';
      resultIcon = Icons.remove;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: resultColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(resultIcon, color: resultColor),
        ),
        title: Text(
          '${game.metadata.white} vs ${game.metadata.black}',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${game.metadata.openingName ?? game.metadata.eco ?? 'Unknown Opening'} • ${game.createdAt.toString().split(' ')[0]}',
          style: const TextStyle(color: AppColors.textMuted),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: resultColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            resultText,
            style: TextStyle(
              color: resultColor,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
        onTap: () {
          ref.read(selectedGameProvider.notifier).state = game;
          // Navigate to analysis tab
        },
      ),
    );
  }

  Widget _buildPerformanceCard(BuildContext context, dynamic progress) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Performance Trend',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 20),
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: AppColors.deepBlack,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: progress != null && progress.weaknessesTrend.isNotEmpty
                  ? _buildMiniChart(progress.weaknessesTrend)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.show_chart,
                          color: AppColors.textMuted.withOpacity(0.5),
                          size: 48,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Play more games to see trends',
                          style: TextStyle(
                            color: AppColors.textMuted.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniChart(Map<String, double> data) {
    final entries = data.entries.toList();
    final maxVal = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: entries.map((e) {
          final height = maxVal > 0 ? (e.value / maxVal) * 100 : 0.0;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: AppColors.gold.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    e.key.substring(0, 3),
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 10),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
