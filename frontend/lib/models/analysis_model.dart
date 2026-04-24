class AnalysisResult {
  final String gameId;
  final List<MoveData> moves;
  final double accuracyWhite;
  final double accuracyBlack;
  final List<Map<String, dynamic>> keyMoments;
  final List<String> weaknesses;
  final List<String> strengths;
  final DateTime generatedAt;

  AnalysisResult({
    required this.gameId,
    required this.moves,
    required this.accuracyWhite,
    required this.accuracyBlack,
    this.keyMoments = const [],
    this.weaknesses = const [],
    this.strengths = const [],
    required this.generatedAt,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) => AnalysisResult(
        gameId: json['game_id'] as String,
        moves: (json['moves'] as List? ?? [])
            .map((e) => MoveData.fromJson(e as Map<String, dynamic>))
            .toList(),
        accuracyWhite: (json['accuracy_white'] as num).toDouble(),
        accuracyBlack: (json['accuracy_black'] as num).toDouble(),
        keyMoments: (json['key_moments'] as List? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList(),
        weaknesses: (json['weaknesses'] as List? ?? [])
            .map((e) => e as String)
            .toList(),
        strengths:
            (json['strengths'] as List? ?? []).map((e) => e as String).toList(),
        generatedAt: DateTime.parse(json['generated_at'] as String),
      );
}

class MoveData {
  final int moveNumber;
  final String san;
  final String uci;
  final String fen;
  final double? evaluation;
  final String? classification;
  final String? phase;
  final String? bestMove;
  final double? bestEval;
  final int? timeSpentMs;

  MoveData({
    required this.moveNumber,
    required this.san,
    required this.uci,
    required this.fen,
    this.evaluation,
    this.classification,
    this.phase,
    this.bestMove,
    this.bestEval,
    this.timeSpentMs,
  });

  factory MoveData.fromJson(Map<String, dynamic> json) => MoveData(
        moveNumber: json['move_number'] as int,
        san: json['san'] as String,
        uci: json['uci'] as String,
        fen: json['fen'] as String,
        evaluation: (json['evaluation'] as num?)?.toDouble(),
        classification: json['classification'] as String?,
        phase: json['phase'] as String?,
        bestMove: json['best_move'] as String?,
        bestEval: (json['best_eval'] as num?)?.toDouble(),
        timeSpentMs: json['time_spent_ms'] as int?,
      );
}
