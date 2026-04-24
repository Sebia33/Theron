import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/study_plan_model.dart';
import '../services/api_service.dart';

class StudyNotifier extends StateNotifier<AsyncValue<List<StudyPlanModel>>> {
  final ApiService _api;

  StudyNotifier(this._api) : super(const AsyncValue.data([]));

  Future<void> loadPlans() async {
    state = const AsyncValue.loading();
    try {
      final data = await _api.getStudyPlans();
      final plans = data
          .map((e) => StudyPlanModel.fromJson(e as Map<String, dynamic>))
          .toList();
      state = AsyncValue.data(plans);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<String?> generatePlan() async {
    try {
      await _api.generateStudyPlan();
      await loadPlans();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> completeItem(String planId, String itemId) async {
    try {
      await _api.completeStudyItem(planId, itemId);
      await loadPlans();
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final studyProvider =
    StateNotifierProvider<StudyNotifier, AsyncValue<List<StudyPlanModel>>>(
        (ref) {
  return StudyNotifier(ref.watch(apiServiceProvider));
});
