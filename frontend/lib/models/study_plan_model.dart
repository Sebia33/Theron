class StudyPlanModel {
  final String? id;
  final String userId;
  final String title;
  final String description;
  final List<StudyPlanItemModel> items;
  final List<String> focusAreas;
  final DateTime createdAt;
  final DateTime? updatedAt;

  StudyPlanModel({
    this.id,
    required this.userId,
    required this.title,
    required this.description,
    this.items = const [],
    this.focusAreas = const [],
    required this.createdAt,
    this.updatedAt,
  });

  factory StudyPlanModel.fromJson(Map<String, dynamic> json) => StudyPlanModel(
        id: json['id'] as String?,
        userId: json['user_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        items: (json['items'] as List? ?? [])
            .map((e) => StudyPlanItemModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        focusAreas: (json['focus_areas'] as List? ?? [])
            .map((e) => e as String)
            .toList(),
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'description': description,
        'items': items.map((e) => e.toJson()).toList(),
        'focus_areas': focusAreas,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };
}

class StudyPlanItemModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final int difficulty;
  final int estimatedMinutes;
  final bool completed;
  final List<String> resources;

  StudyPlanItemModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.difficulty = 1,
    this.estimatedMinutes = 15,
    this.completed = false,
    this.resources = const [],
  });

  factory StudyPlanItemModel.fromJson(Map<String, dynamic> json) =>
      StudyPlanItemModel(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        category: json['category'] as String,
        difficulty: json['difficulty'] as int? ?? 1,
        estimatedMinutes: json['estimated_minutes'] as int? ?? 15,
        completed: json['completed'] as bool? ?? false,
        resources:
            (json['resources'] as List? ?? []).map((e) => e as String).toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'difficulty': difficulty,
        'estimated_minutes': estimatedMinutes,
        'completed': completed,
        'resources': resources,
      };
}
