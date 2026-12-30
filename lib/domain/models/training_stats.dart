class StickerStat {
  const StickerStat({
    required this.id,
    this.attempts = 0,
    this.correct = 0,
    this.avgReactionMs = 0,
  });

  final String id; // e.g. 'edge:A', 'corner:M', 'setup_edge:Q'
  final int attempts;
  final int correct;
  final double avgReactionMs;

  double get accuracy => attempts == 0 ? 0 : correct / attempts;

  /// Higher weight = appears more often in adaptive drills.
  double get adaptiveWeight {
    if (attempts == 0) return 2.2;
    final errorRate = 1.0 - accuracy;
    final slowFactor = (avgReactionMs / 2500.0).clamp(0.0, 2.5);
    return (0.6 + errorRate * 5.0 + slowFactor * 0.9).clamp(0.4, 8.0);
  }

  StickerStat record({required bool isCorrect, required int reactionMs}) {
    final newAttempts = attempts + 1;
    final newCorrect = correct + (isCorrect ? 1 : 0);
    final clampedMs = reactionMs.clamp(100, 30000).toDouble();
    final newAvg = attempts == 0
        ? clampedMs
        : avgReactionMs * 0.65 + clampedMs * 0.35;
    return StickerStat(
      id: id,
      attempts: newAttempts,
      correct: newCorrect,
      avgReactionMs: newAvg,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'attempts': attempts,
        'correct': correct,
        'avgReactionMs': avgReactionMs,
      };

  factory StickerStat.fromJson(Map<String, dynamic> json) => StickerStat(
        id: json['id'] as String,
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
        correct: (json['correct'] as num?)?.toInt() ?? 0,
        avgReactionMs: (json['avgReactionMs'] as num?)?.toDouble() ?? 0,
      );
}

class SolveRecord {
  const SolveRecord({
    required this.module,
    required this.scope,
    required this.isSolved,
    required this.memoSeconds,
    required this.timestampIso,
    this.letterCount = 0,
  });

  final String module; // 'tracing' or 'mental_bld'
  final String scope; // 'cornersOnly', 'edgesOnly', 'full'
  final bool isSolved;
  final double memoSeconds;
  final String timestampIso;
  final int letterCount;

  Map<String, dynamic> toJson() => {
        'module': module,
        'scope': scope,
        'isSolved': isSolved,
        'memoSeconds': memoSeconds,
        'timestampIso': timestampIso,
        'letterCount': letterCount,
      };

  factory SolveRecord.fromJson(Map<String, dynamic> json) => SolveRecord(
        module: json['module'] as String? ?? 'tracing',
        scope: json['scope'] as String? ?? 'full',
        isSolved: json['isSolved'] as bool? ?? false,
        memoSeconds: (json['memoSeconds'] as num?)?.toDouble() ?? 0,
        timestampIso: json['timestampIso'] as String? ?? '',
        letterCount: (json['letterCount'] as num?)?.toInt() ?? 0,
      );
}
