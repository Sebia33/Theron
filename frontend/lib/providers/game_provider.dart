import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/game_model.dart';
import '../services/api_service.dart';

class GameNotifier extends StateNotifier<AsyncValue<List<GameModel>>> {
  final ApiService _api;

  GameNotifier(this._api) : super(const AsyncValue.data([]));

  Future<void> loadGames({int limit = 20}) async {
    state = const AsyncValue.loading();
    try {
      final data = await _api.getGames(limit: limit);
      final games = data
          .map((e) => GameModel.fromJson(e as Map<String, dynamic>))
          .toList();
      state = AsyncValue.data(games);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<String?> importLichess(String username, {int maxGames = 10}) async {
    try {
      await _api.importLichess(username, maxGames: maxGames);
      await loadGames();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> importPgn(String pgn) async {
    try {
      await _api.importPgn(pgn);
      await loadGames();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteGame(String gameId) async {
    try {
      await _api.deleteGame(gameId);
      await loadGames();
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final gameProvider =
    StateNotifierProvider<GameNotifier, AsyncValue<List<GameModel>>>((ref) {
  return GameNotifier(ref.watch(apiServiceProvider));
});

final selectedGameProvider = StateProvider<GameModel?>((ref) => null);
