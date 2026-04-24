import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/puzzle_model.dart';
import '../services/api_service.dart';

class PuzzleNotifier extends StateNotifier<AsyncValue<List<PuzzleModel>>> {
  final ApiService _api;

  PuzzleNotifier(this._api) : super(const AsyncValue.data([]));

  Future<void> loadPuzzles({int limit = 20, bool unsolvedOnly = true}) async {
    state = const AsyncValue.loading();
    try {
      final data =
          await _api.getPuzzles(limit: limit, unsolvedOnly: unsolvedOnly);
      final puzzles = data
          .map((e) => PuzzleModel.fromJson(e as Map<String, dynamic>))
          .toList();
      state = AsyncValue.data(puzzles);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<Map<String, dynamic>?> attemptPuzzle(
      String puzzleId, List<String> moves) async {
    try {
      return await _api.attemptPuzzle(puzzleId, moves);
    } catch (e) {
      return null;
    }
  }

  Future<String?> getHint(String puzzleId) async {
    try {
      final data = await _api.getPuzzleHint(puzzleId);
      return data['hint'] as String?;
    } catch (e) {
      return null;
    }
  }
}

final puzzleProvider =
    StateNotifierProvider<PuzzleNotifier, AsyncValue<List<PuzzleModel>>>((ref) {
  return PuzzleNotifier(ref.watch(apiServiceProvider));
});

final currentPuzzleIndexProvider = StateProvider<int>((ref) => 0);
