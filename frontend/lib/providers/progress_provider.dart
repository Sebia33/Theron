import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/progress_model.dart';
import '../services/api_service.dart';

class ProgressNotifier
    extends StateNotifier<AsyncValue<ProgressSnapshotModel?>> {
  final ApiService _api;

  ProgressNotifier(this._api) : super(const AsyncValue.data(null));

  Future<void> loadSnapshot() async {
    state = const AsyncValue.loading();
    try {
      final data = await _api.getProgressSnapshot();
      state = AsyncValue.data(ProgressSnapshotModel.fromJson(data));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

class StatsNotifier extends StateNotifier<AsyncValue<DetailedStatsModel?>> {
  final ApiService _api;

  StatsNotifier(this._api) : super(const AsyncValue.data(null));

  Future<void> loadStats() async {
    state = const AsyncValue.loading();
    try {
      final data = await _api.getDetailedStats();
      state = AsyncValue.data(DetailedStatsModel.fromJson(data));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final progressProvider =
    StateNotifierProvider<ProgressNotifier, AsyncValue<ProgressSnapshotModel?>>(
        (ref) {
  return ProgressNotifier(ref.watch(apiServiceProvider));
});

final statsProvider =
    StateNotifierProvider<StatsNotifier, AsyncValue<DetailedStatsModel?>>(
        (ref) {
  return StatsNotifier(ref.watch(apiServiceProvider));
});
