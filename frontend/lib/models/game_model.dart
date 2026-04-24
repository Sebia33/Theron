class GameModel {
  final String? id;
  final String userId;
  final GameMetadata metadata;
  final String pgn;
  final List<MoveData> moves;
  final double? accuracyWhite;
  final double? accuracyBlack;
  final String analysisStatus;
  final DateTime createdAt;
  final DateTime? analyzedAt;

  GameModel({
    this.id,
    required this.userId,
    required this.metadata,
    required this.pgn,
    this.moves = const [],
    this.accuracyWhite,
    this.accuracyBlack,
    this.analysisStatus = 'pending',
    required this.createdAt,
    this.analyzedAt,
  });

  factory GameModel.fromJson(Map<String, dynamic> json) => GameModel(
        id: json['id'] as String?,
        userId: json['user_id'] as String,
        metadata:
            GameMetadata.fromJson(json['metadata'] as Map<String, dynamic>),
        pgn: json['pgn'] as String,
        moves: (json['moves'] as List? ?? [])
            .map((e) => MoveData.fromJson(e as Map<String, dynamic>))
            .toList(),
        accuracyWhite: (json['accuracy_white'] as num?)?.toDouble(),
        accuracyBlack: (json['accuracy_black'] as num?)?.toDouble(),
        analysisStatus: json['analysis_status'] as String? ?? 'pending',
        createdAt: DateTime.parse(json['created_at'] as String),
        analyzedAt: json['analyzed_at'] != null
            ? DateTime.parse(json['analyzed_at'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'metadata': metadata.toJson(),
        'pgn': pgn,
        'moves': moves.map((e) => e.toJson()).toList(),
        'accuracy_white': accuracyWhite,
        'accuracy_black': accuracyBlack,
        'analysis_status': analysisStatus,
        'created_at': createdAt.toIso8601String(),
        'analyzed_at': analyzedAt?.toIso8601String(),
      };
}

class GameMetadata {
  final String? event;
  final String? site;
  final String? date;
  final String? round;
  final String white;
  final String black;
  final String result;
  final int? whiteElo;
  final int? blackElo;
  final String? eco;
  final String? openingName;
  final String? timeControl;
  final String? termination;

  GameMetadata({
    this.event,
    this.site,
    this.date,
    this.round,
    required this.white,
    required this.black,
    this.result = '*',
    this.whiteElo,
    this.blackElo,
    this.eco,
    this.openingName,
    this.timeControl,
    this.termination,
  });

  factory GameMetadata.fromJson(Map<String, dynamic> json) => GameMetadata(
        event: json['event'] as String?,
        site: json['site'] as String?,
        date: json['date'] as String?,
        round: json['round'] as String?,
        white: json['white'] as String,
        black: json['black'] as String,
        result: json['result'] as String? ?? '*',
        whiteElo: json['white_elo'] as int?,
        blackElo: json['black_elo'] as int?,
        eco: json['eco'] as String?,
        openingName: json['opening_name'] as String?,
        timeControl: json['time_control'] as String?,
        termination: json['termination'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'event': event,
        'site': site,
        'date': date,
        'round': round,
        'white': white,
        'black': black,
        'result': result,
        'white_elo': whiteElo,
        'black_elo': blackElo,
        'eco': eco,
        'opening_name': openingName,
        'time_control': timeControl,
        'termination': termination,
      };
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

  Map<String, dynamic> toJson() => {
        'move_number': moveNumber,
        'san': san,
        'uci': uci,
        'fen': fen,
        'evaluation': evaluation,
        'classification': classification,
        'phase': phase,
        'best_move': bestMove,
        'best_eval': bestEval,
        'time_spent_ms': timeSpentMs,
      };
}
