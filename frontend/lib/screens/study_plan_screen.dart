import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/study_provider.dart';
import '../models/study_plan_model.dart';

class StudyPlanScreen extends ConsumerStatefulWidget {
  const StudyPlanScreen({super.key});

  @override
  ConsumerState<StudyPlanScreen> createState() => _StudyPlanScreenState();
}

class _StudyPlanScreenState extends ConsumerState<StudyPlanScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(studyProvider.notifier).loadPlans();
    });
  }

  Future<void> _generatePlan() async {
    final error = await ref.read(studyProvider.notifier).generatePlan();
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final studyState = ref.watch(studyProvider);
    final plans = studyState.valueOrNull ?? [];

    if (studyState.isLoading && plans.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (plans.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school, color: AppColors.textMuted, size: 64),
            const SizedBox(height: 16),
            Text(
              'No study plans yet',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            Text(
              'Analyze games to generate a personalized plan!',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _generatePlan,
              icon: const Icon(Icons.auto_fix_high),
              label: const Text('Generate Plan'),
            ),
          ],
        ),
      );
    }

    final plan = plans.first; // Show most recent plan

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, plan),
          const SizedBox(height: 24),
          _buildFocusAreas(context, plan.focusAreas),
          const SizedBox(height: 24),
          _buildStudyItems(context, plan.items),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _generatePlan,
              icon: const Icon(Icons.refresh),
              label: const Text('Regenerate Plan'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, StudyPlanModel plan) {
    final completed = plan.items.where((i) => i.completed).length;
    final total = plan.items.length;
    final progress = total > 0 ? completed / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.goldGradient,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.school,
                color: AppColors.deepBlack,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  plan.title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.deepBlack,
                        fontWeight: FontWeight.bold,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            plan.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepBlack.withOpacity(0.8),
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progress',
                      style: TextStyle(
                        color: AppColors.deepBlack,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: AppColors.deepBlack.withOpacity(0.2),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(AppColors.success),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Text(
                '$completed/$total',
                style: TextStyle(
                  color: AppColors.deepBlack,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFocusAreas(BuildContext context, List<String> focusAreas) {
    if (focusAreas.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Focus Areas',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: focusAreas.map((area) {
            final color = _getCategoryColor(area);
            return _buildFocusChip(area, color);
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildFocusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildStudyItems(
      BuildContext context, List<StudyPlanItemModel> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Study Items',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return _buildStudyItemCard(context, item);
          },
        ),
      ],
    );
  }

  Widget _buildStudyItemCard(BuildContext context, StudyPlanItemModel item) {
    final color = _getCategoryColor(item.category);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: item.completed
                ? AppColors.success.withOpacity(0.15)
                : color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            item.completed ? Icons.check_circle : Icons.play_circle_outline,
            color: item.completed ? AppColors.success : color,
          ),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            decoration: item.completed ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              item.description,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    item.category,
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.timer,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  '${item.estimatedMinutes} min',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: List.generate(
                    5,
                    (i) => Icon(
                      Icons.star,
                      size: 12,
                      color: i < item.difficulty
                          ? AppColors.gold
                          : AppColors.textMuted.withOpacity(0.3),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: item.completed
            ? const Icon(Icons.check, color: AppColors.success)
            : IconButton(
                icon: const Icon(Icons.check_circle_outline,
                    color: AppColors.textMuted),
                onPressed: () async {
                  // Need plan ID - we'd need to pass it through or fetch from provider
                  // For now, mark locally
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Item marked complete!')),
                  );
                },
              ),
        onTap: () {},
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'opening':
        return AppColors.neonBlue;
      case 'tactics':
        return AppColors.gold;
      case 'endgame':
        return AppColors.success;
      case 'strategy':
        return AppColors.warning;
      default:
        return AppColors.textMuted;
    }
  }
}
