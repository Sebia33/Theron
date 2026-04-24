import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/puzzle_provider.dart';
import '../widgets/chess_board_widget.dart';

class PuzzleTrainerScreen extends ConsumerStatefulWidget {
  const PuzzleTrainerScreen({super.key});

  @override
  ConsumerState<PuzzleTrainerScreen> createState() =>
      _PuzzleTrainerScreenState();
}

class _PuzzleTrainerScreenState extends ConsumerState<PuzzleTrainerScreen> {
  bool _showSolution = false;
  String? _feedbackMessage;
  Color? _feedbackColor;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(puzzleProvider.notifier)
          .loadPuzzles(limit: 20, unsolvedOnly: true);
    });
  }

  Future<void> _attemptPuzzle(String puzzleId, List<String> solution) async {
    final result = await ref
        .read(puzzleProvider.notifier)
        .attemptPuzzle(puzzleId, solution);
    if (result == null) return;

    final correct = result['correct'] as bool? ?? false;
    setState(() {
      _feedbackMessage = result['message'] as String? ??
          (correct ? 'Correct!' : 'Keep trying!');
      _feedbackColor = correct ? AppColors.success : AppColors.error;
      _showSolution = !correct;
    });

    if (correct) {
      // Refresh puzzles after a delay
      Future.delayed(const Duration(seconds: 1), () {
        ref
            .read(puzzleProvider.notifier)
            .loadPuzzles(limit: 20, unsolvedOnly: true);
        setState(() {
          _showSolution = false;
          _feedbackMessage = null;
        });
      });
    }
  }

  Future<void> _showHint(String puzzleId) async {
    final hint = await ref.read(puzzleProvider.notifier).getHint(puzzleId);
    if (hint != null) {
      setState(() {
        _showSolution = true;
        _feedbackMessage = 'Hint: $hint';
        _feedbackColor = AppColors.warning;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final puzzleState = ref.watch(puzzleProvider);
    final currentIndex = ref.watch(currentPuzzleIndexProvider);
    final puzzles = puzzleState.valueOrNull ?? [];

    if (puzzles.isEmpty) {
      return Center(
        child: puzzleState.isLoading
            ? const CircularProgressIndicator()
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.extension, color: AppColors.textMuted, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    'No puzzles available',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Analyze games to generate puzzles!',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
      );
    }

    final puzzle = puzzles[currentIndex.clamp(0, puzzles.length - 1)];

    return Column(
      children: [
        // Difficulty & Theme Header
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Puzzle ${currentIndex + 1}/${puzzles.length}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Difficulty: ${puzzle.difficulty}/10',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: List.generate(
                  10,
                  (index) => Icon(
                    Icons.local_fire_department,
                    color: index < puzzle.difficulty
                        ? AppColors.error
                        : AppColors.textMuted.withOpacity(0.3),
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Puzzle Board
        Expanded(
          flex: 3,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: ChessBoardWidget(
                fen: puzzle.fen,
                size: MediaQuery.of(context).size.width - 64,
              ),
            ),
          ),
        ),

        // Feedback
        if (_feedbackMessage != null)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: _feedbackColor?.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _feedbackColor!.withOpacity(0.3)),
            ),
            child: Text(
              _feedbackMessage!,
              style: TextStyle(
                color: _feedbackColor,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ),

        // Controls
        Expanded(
          flex: 2,
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_showSolution)
                  ElevatedButton.icon(
                    onPressed: () => _showHint(puzzle.id!),
                    icon: const Icon(Icons.lightbulb_outline),
                    label: const Text('Show Hint'),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildFeedbackButton(
                        icon: Icons.check_circle,
                        label: 'Got It',
                        color: AppColors.success,
                        onTap: () {
                          _attemptPuzzle(puzzle.id!, puzzle.solution);
                        },
                      ),
                      const SizedBox(width: 16),
                      _buildFeedbackButton(
                        icon: Icons.cancel,
                        label: 'Missed',
                        color: AppColors.error,
                        onTap: () {
                          setState(() {
                            _showSolution = false;
                            _feedbackMessage = null;
                          });
                        },
                      ),
                    ],
                  ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.skip_previous),
                      onPressed: currentIndex > 0
                          ? () {
                              ref
                                  .read(currentPuzzleIndexProvider.notifier)
                                  .state--;
                              setState(() {
                                _showSolution = false;
                                _feedbackMessage = null;
                              });
                            }
                          : null,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: () {
                        if (currentIndex < puzzles.length - 1) {
                          ref.read(currentPuzzleIndexProvider.notifier).state++;
                          setState(() {
                            _showSolution = false;
                            _feedbackMessage = null;
                          });
                        }
                      },
                      child: const Text('Next Puzzle'),
                    ),
                    const SizedBox(width: 16),
                    IconButton(
                      icon: const Icon(Icons.skip_next),
                      onPressed: currentIndex < puzzles.length - 1
                          ? () {
                              ref
                                  .read(currentPuzzleIndexProvider.notifier)
                                  .state++;
                              setState(() {
                                _showSolution = false;
                                _feedbackMessage = null;
                              });
                            }
                          : null,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeedbackButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
