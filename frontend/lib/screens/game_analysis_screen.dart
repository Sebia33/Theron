import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/game_provider.dart';
import '../providers/analysis_provider.dart';
import '../widgets/chess_board_widget.dart';
import '../models/game_model.dart';

class GameAnalysisScreen extends ConsumerStatefulWidget {
  const GameAnalysisScreen({super.key});

  @override
  ConsumerState<GameAnalysisScreen> createState() => _GameAnalysisScreenState();
}

class _GameAnalysisScreenState extends ConsumerState<GameAnalysisScreen> {
  int _currentMoveIndex = 0;
  bool _showBestMove = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(gameProvider.notifier).loadGames(limit: 10);
    });
  }

  Color _getClassificationColor(String? classification) {
    switch (classification) {
      case 'brilliant':
        return const Color(0xFF1BADA6);
      case 'great':
        return const Color(0xFF5C8BB0);
      case 'best':
        return AppColors.success;
      case 'excellent':
        return AppColors.success;
      case 'good':
        return AppColors.textSecondary;
      case 'inaccuracy':
        return AppColors.warning;
      case 'mistake':
      case 'blunder':
        return AppColors.error;
      default:
        return AppColors.textMuted;
    }
  }

  String _getInitialFen() {
    return 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
  }

  @override
  Widget build(BuildContext context) {
    final selectedGame = ref.watch(selectedGameProvider);
    final gamesState = ref.watch(gameProvider);
    final analysisState = ref.watch(analysisProvider);

    final game = selectedGame;
    final games = gamesState.valueOrNull ?? [];
    final analysis = analysisState.valueOrNull;

    // If no game selected but games available, auto-select first
    if (game == null && games.isNotEmpty && selectedGame == null) {
      Future.microtask(() {
        ref.read(selectedGameProvider.notifier).state = games.first;
        if (games.first.id != null) {
          ref.read(analysisProvider.notifier).loadAnalysis(games.first.id!);
        }
      });
    }

    // Load analysis when game changes
    if (game?.id != null && analysis == null && !analysisState.isLoading) {
      Future.microtask(() {
        ref.read(analysisProvider.notifier).loadAnalysis(game!.id!);
      });
    }

    final moves = analysis?.moves ?? [];
    final currentFen = moves.isNotEmpty && _currentMoveIndex < moves.length
        ? moves[_currentMoveIndex].fen
        : game?.pgn != null && game!.pgn.isNotEmpty
            ? _getInitialFen()
            : _getInitialFen();

    final whiteAcc = analysis?.accuracyWhite ?? game?.accuracyWhite;
    final blackAcc = analysis?.accuracyBlack ?? game?.accuracyBlack;

    return Column(
      children: [
        // Game selector
        if (games.length > 1)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<GameModel>(
                isExpanded: true,
                value: game,
                dropdownColor: AppColors.surface,
                style: const TextStyle(color: AppColors.textPrimary),
                hint: const Text('Select a game',
                    style: TextStyle(color: AppColors.textMuted)),
                items: games.map((g) {
                  return DropdownMenuItem(
                    value: g,
                    child: Text(
                      '${g.metadata.white} vs ${g.metadata.black}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (g) {
                  if (g != null) {
                    ref.read(selectedGameProvider.notifier).state = g;
                    setState(() => _currentMoveIndex = 0);
                    if (g.id != null) {
                      ref.read(analysisProvider.notifier).loadAnalysis(g.id!);
                    }
                  }
                },
              ),
            ),
          ),

        // Chess Board Area
        Expanded(
          flex: 3,
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                Center(
                  child: ChessBoardWidget(
                    fen: currentFen,
                    size: MediaQuery.of(context).size.width - 64,
                  ),
                ),
                // Evaluation Bar
                Positioned(
                  left: 8,
                  top: 16,
                  bottom: 16,
                  child: Container(
                    width: 8,
                    decoration: BoxDecoration(
                      color: AppColors.deepBlack,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: _buildEvalBar(moves, _currentMoveIndex),
                  ),
                ),
                // Analysis status
                if (game?.analysisStatus == 'pending' ||
                    game?.analysisStatus == 'processing')
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(AppColors.warning),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            game?.analysisStatus == 'pending'
                                ? 'Analysis Pending'
                                : 'Analyzing...',
                            style: TextStyle(
                                color: AppColors.warning, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Move List & Controls
        Expanded(
          flex: 2,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Move List',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Row(
                        children: [
                          if (whiteAcc != null)
                            _buildClassificationBadge('W', AppColors.success,
                                '${whiteAcc.toStringAsFixed(0)}%'),
                          const SizedBox(width: 8),
                          if (blackAcc != null)
                            _buildClassificationBadge('B', AppColors.error,
                                '${blackAcc.toStringAsFixed(0)}%'),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: moves.isEmpty
                      ? Center(
                          child: analysisState.isLoading
                              ? const CircularProgressIndicator()
                              : Text(
                                  'No analysis available',
                                  style: TextStyle(color: AppColors.textMuted),
                                ),
                        )
                      : ListView.builder(
                          itemCount: moves.length,
                          itemBuilder: (context, index) {
                            final move = moves[index];
                            final isSelected = index == _currentMoveIndex;
                            return ListTile(
                              dense: true,
                              selected: isSelected,
                              selectedTileColor:
                                  AppColors.gold.withOpacity(0.1),
                              leading: Text(
                                '${move.moveNumber}${move.san.contains('...') ? '' : '.'}',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                              title: Text(
                                move.san.replaceAll(RegExp(r'\d+\.+\s*'), ''),
                                style: TextStyle(
                                  color: isSelected
                                      ? AppColors.gold
                                      : AppColors.textPrimary,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                              trailing: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _getClassificationColor(
                                      move.classification),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              onTap: () =>
                                  setState(() => _currentMoveIndex = index),
                            );
                          },
                        ),
                ),
                // Navigation Controls
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.first_page),
                        onPressed: () => setState(() => _currentMoveIndex = 0),
                        color: AppColors.textSecondary,
                      ),
                      IconButton(
                        icon: const Icon(Icons.navigate_before),
                        onPressed: () {
                          if (_currentMoveIndex > 0) {
                            setState(() => _currentMoveIndex--);
                          }
                        },
                        color: AppColors.textSecondary,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          moves.isNotEmpty && _currentMoveIndex < moves.length
                              ? moves[_currentMoveIndex]
                                  .san
                                  .replaceAll(RegExp(r'\d+\.+\s*'), '')
                              : '-',
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.navigate_next),
                        onPressed: () {
                          if (_currentMoveIndex < moves.length - 1) {
                            setState(() => _currentMoveIndex++);
                          }
                        },
                        color: AppColors.textSecondary,
                      ),
                      IconButton(
                        icon: const Icon(Icons.last_page),
                        onPressed: () => setState(
                            () => _currentMoveIndex = moves.length - 1),
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildEvalBar(List<dynamic> moves, int currentIndex) {
    double eval = 0.0;
    if (moves.isNotEmpty && currentIndex < moves.length) {
      eval = moves[currentIndex].evaluation ?? 0.0;
    }
    // Clamp eval to +/- 5 for display
    final clamped = eval.clamp(-5.0, 5.0);
    final whitePct = ((clamped + 5) / 10 * 100).toInt();

    return Column(
      children: [
        Expanded(
          flex: whitePct,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(4),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 100 - whitePct,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClassificationBadge(String label, Color color, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
