import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/analysis_model.dart';
import '../services/api_service.dart';

class AnalysisNotifier extends StateNotifier<AsyncValue<AnalysisResult?>> {
  final ApiService _api;

  AnalysisNotifier(this._api) : super(const AsyncValue.data(null));

  Future<void> loadAnalysis(String gameId) async {
    state = const AsyncValue.loading();
    try {
      final data = await _api.getAnalysis(gameId);
      if (data.containsKey('status') && data['status'] == 'pending') {
        state = const AsyncValue.data(null);
      } else {
        state = AsyncValue.data(AnalysisResult.fromJson(data));
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<String?> triggerAnalysis(String gameId) async {
    try {
      await _api.triggerAnalysis(gameId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<Map<String, dynamic>?> getReport(String gameId) async {
    try {
      return await _api.getAnalysisReport(gameId);
    } catch (e) {
      return null;
    }
  }
}

final analysisProvider =
    StateNotifierProvider<AnalysisNotifier, AsyncValue<AnalysisResult?>>((ref) {
  return AnalysisNotifier(ref.watch(apiServiceProvider));
});
