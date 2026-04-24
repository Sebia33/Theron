class PuzzleModel {
  final String? id;
  final String userId;
  final String fen;
  final List<String> solution;
  final int difficulty;
  final List<String> tags;
  final String? sourceGameId;
  final int? sourceMoveNumber;
  final DateTime createdAt;
  final bool solved;
  final int attempts;

  PuzzleModel({
    this.id,
    required this.userId,
    required this.fen,
    required this.solution,
    this.difficulty = 1,
    this.tags = const [],
    this.sourceGameId,
    this.sourceMoveNumber,
    required this.createdAt,
    this.solved = false,
    this.attempts = 0,
  });

  factory PuzzleModel.fromJson(Map<String, dynamic> json) => PuzzleModel(
        id: json['id'] as String?,
        userId: json['user_id'] as String,
        fen: json['fen'] as String,
        solution:
            (json['solution'] as List? ?? []).map((e) => e as String).toList(),
        difficulty: json['difficulty'] as int? ?? 1,
        tags: (json['tags'] as List? ?? []).map((e) => e as String).toList(),
        sourceGameId: json['source_game_id'] as String?,
        sourceMoveNumber: json['source_move_number'] as int?,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : DateTime.now(),
        solved: json['solved'] as bool? ?? false,
        attempts: json['attempts'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'fen': fen,
        'solution': solution,
        'difficulty': difficulty,
        'tags': tags,
        'source_game_id': sourceGameId,
        'source_move_number': sourceMoveNumber,
        'created_at': createdAt.toIso8601String(),
        'solved': solved,
        'attempts': attempts,
      };
}
