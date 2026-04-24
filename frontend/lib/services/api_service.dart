import 'package:dio/dio.dart';
import '../core/constants.dart';
import 'storage_service.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

class ApiService {
  late final Dio _dio;
  final StorageService _storage = StorageService();

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: AppConstants.apiTimeout,
        receiveTimeout: AppConstants.apiTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = _storage.getString(AppConstants.tokenKey);
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            _storage.remove(AppConstants.tokenKey);
          }
          handler.next(error);
        },
      ),
    );
  }

  Dio get client => _dio;

  // Auth
  Future<Map<String, dynamic>> register(String email, String password,
      {String? displayName}) async {
    final response = await _dio.post('/auth/register', data: {
      'email': email,
      'password': password,
      'display_name': displayName,
    });
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await _dio.get('/auth/me');
    return response.data as Map<String, dynamic>;
  }

  // Games
  Future<List<dynamic>> getGames({int limit = 20}) async {
    final response =
        await _dio.get('/games/', queryParameters: {'limit': limit});
    return response.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> getGame(String gameId) async {
    final response = await _dio.get('/games/$gameId');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> importLichess(String username,
      {int maxGames = 10}) async {
    final response = await _dio.post('/games/import/lichess', data: {
      'lichess_username': username,
      'max_games': maxGames,
    });
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> importPgn(String pgn) async {
    final response = await _dio.post('/games/import/pgn', data: {'pgn': pgn});
    return response.data as Map<String, dynamic>;
  }

  Future<void> deleteGame(String gameId) async {
    await _dio.delete('/games/$gameId');
  }

  // Analysis
  Future<Map<String, dynamic>> getAnalysis(String gameId) async {
    final response = await _dio.get('/analysis/game/$gameId');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> triggerAnalysis(String gameId) async {
    final response = await _dio.post('/analysis/game/$gameId/trigger');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getAnalysisReport(String gameId) async {
    final response = await _dio.get('/analysis/game/$gameId/report');
    return response.data as Map<String, dynamic>;
  }

  // Puzzles
  Future<List<dynamic>> getPuzzles(
      {int limit = 20,
      int? difficulty,
      String? tag,
      bool unsolvedOnly = false}) async {
    final response = await _dio.get('/puzzles/', queryParameters: {
      'limit': limit,
      if (difficulty != null) 'difficulty': difficulty,
      if (tag != null) 'tag': tag,
      'unsolved_only': unsolvedOnly,
    });
    return response.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> getDailyPuzzle() async {
    final response = await _dio.get('/puzzles/daily');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> attemptPuzzle(
      String puzzleId, List<String> moves) async {
    final response = await _dio.post('/puzzles/$puzzleId/attempt', data: moves);
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getPuzzleHint(String puzzleId) async {
    final response = await _dio.get('/puzzles/$puzzleId/hint');
    return response.data as Map<String, dynamic>;
  }

  // Study Plans
  Future<List<dynamic>> getStudyPlans() async {
    final response = await _dio.get('/study/plans');
    return response.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> generateStudyPlan() async {
    final response = await _dio.post('/study/plans/generate');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getStudyPlan(String planId) async {
    final response = await _dio.get('/study/plans/$planId');
    return response.data as Map<String, dynamic>;
  }

  Future<void> completeStudyItem(String planId, String itemId) async {
    await _dio.put('/study/plans/$planId/items/$itemId/complete');
  }

  // Coaching
  Future<Map<String, dynamic>> sendCoachingMessage(String content,
      {String? gameId, Map<String, dynamic>? context}) async {
    final response = await _dio.post('/coaching/chat', data: {
      'content': content,
      'game_id': gameId,
      'context': context,
    });
    return response.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getChatHistory({String? gameId, int limit = 50}) async {
    final response = await _dio.get('/coaching/chat/history', queryParameters: {
      if (gameId != null) 'game_id': gameId,
      'limit': limit,
    });
    return response.data as List<dynamic>;
  }

  // Progress
  Future<Map<String, dynamic>> getProgressSnapshot() async {
    final response = await _dio.get('/progress/snapshot');
    return response.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getProgressHistory({int days = 30}) async {
    final response =
        await _dio.get('/progress/history', queryParameters: {'days': days});
    return response.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> getDetailedStats() async {
    final response = await _dio.get('/progress/stats');
    return response.data as Map<String, dynamic>;
  }
}
