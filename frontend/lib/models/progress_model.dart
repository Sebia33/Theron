class ProgressSnapshotModel {
  final String userId;
  final DateTime date;
  final int totalGames;
  final double averageAccuracy;
  final int puzzlesSolved;
  final int puzzlesAttempted;
  final int studyMinutes;
  final int? ratingEstimate;
  final Map<String, double> weaknessesTrend;
  final Map<String, double> strengthsTrend;

  ProgressSnapshotModel({
    required this.userId,
    required this.date,
    this.totalGames = 0,
    this.averageAccuracy = 0.0,
    this.puzzlesSolved = 0,
    this.puzzlesAttempted = 0,
    this.studyMinutes = 0,
    this.ratingEstimate,
    this.weaknessesTrend = const {},
    this.strengthsTrend = const {},
  });

  factory ProgressSnapshotModel.fromJson(Map<String, dynamic> json) =>
      ProgressSnapshotModel(
        userId: json['user_id'] as String,
        date: DateTime.parse(json['date'] as String),
        totalGames: json['total_games'] as int? ?? 0,
        averageAccuracy: (json['average_accuracy'] as num?)?.toDouble() ?? 0.0,
        puzzlesSolved: json['puzzles_solved'] as int? ?? 0,
        puzzlesAttempted: json['puzzles_attempted'] as int? ?? 0,
        studyMinutes: json['study_minutes'] as int? ?? 0,
        ratingEstimate: json['rating_estimate'] as int?,
        weaknessesTrend:
            (json['weaknesses_trend'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, (v as num).toDouble()),
                ) ??
                {},
        strengthsTrend: (json['strengths_trend'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, (v as num).toDouble()),
            ) ??
            {},
      );
}

class DetailedStatsModel {
  final int totalGames;
  final int wins;
  final int losses;
  final int draws;
  final double winRate;
  final double averageAccuracy;
  final Map<String, double> phasePerformance;
  final List<String> recentForm;

  DetailedStatsModel({
    this.totalGames = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.winRate = 0.0,
    this.averageAccuracy = 0.0,
    this.phasePerformance = const {},
    this.recentForm = const [],
  });

  factory DetailedStatsModel.fromJson(Map<String, dynamic> json) =>
      DetailedStatsModel(
        totalGames: json['total_games'] as int? ?? 0,
        wins: json['wins'] as int? ?? 0,
        losses: json['losses'] as int? ?? 0,
        draws: json['draws'] as int? ?? 0,
        winRate: (json['win_rate'] as num?)?.toDouble() ?? 0.0,
        averageAccuracy: (json['average_accuracy'] as num?)?.toDouble() ?? 0.0,
        phasePerformance:
            (json['phase_performance'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, (v as num).toDouble()),
                ) ??
                {},
        recentForm: (json['recent_form'] as List? ?? [])
            .map((e) => e as String)
            .toList(),
      );
}
