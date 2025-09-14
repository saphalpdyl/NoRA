class PacingDataPoint {
  final int sentenceIndex;
  final int referenceIndex;
  final double timestamp;
  final double? sentenceStartTime;
  final double? sentenceEndTime;
  final double actualWpm;
  final double expectedWpm;
  final double pacingRatio;
  final String pacingCategory;
  final double deviationPercentage;
  final double durationSeconds;
  final String sentenceText;

  PacingDataPoint({
    required this.sentenceIndex,
    required this.referenceIndex,
    required this.timestamp,
    this.sentenceStartTime,
    this.sentenceEndTime,
    required this.actualWpm,
    required this.expectedWpm,
    required this.pacingRatio,
    required this.pacingCategory,
    required this.deviationPercentage,
    required this.durationSeconds,
    required this.sentenceText,
  });

  factory PacingDataPoint.fromJson(Map<String, dynamic> json) {
    return PacingDataPoint(
      sentenceIndex: json['sentence_index'] as int,
      referenceIndex: json['reference_index'] as int,
      timestamp: (json['timestamp'] as num).toDouble(),
      sentenceStartTime: json['sentence_start_time']?.toDouble(),
      sentenceEndTime: json['sentence_end_time']?.toDouble(),
      actualWpm: (json['actual_wpm'] as num).toDouble(),
      expectedWpm: (json['expected_wpm'] as num).toDouble(),
      pacingRatio: (json['pacing_ratio'] as num).toDouble(),
      pacingCategory: json['pacing_category'] as String,
      deviationPercentage: (json['deviation_percentage'] as num).toDouble(),
      durationSeconds: (json['duration_seconds'] as num).toDouble(),
      sentenceText: json['sentence_text'] as String,
    );
  }
}

class PacingSummary {
  final int totalSentences;
  final double averageWpm;
  final double averageDeviation;
  final Map<String, int> categoryDistribution;
  final double consistencyScore;
  final List<PacingDataPoint> pacingOverTime;

  PacingSummary({
    required this.totalSentences,
    required this.averageWpm,
    required this.averageDeviation,
    required this.categoryDistribution,
    required this.consistencyScore,
    required this.pacingOverTime,
  });

  factory PacingSummary.fromJson(Map<String, dynamic> json) {
    final pacingOverTimeList = (json['pacing_over_time'] as List)
        .map((item) => PacingDataPoint.fromJson(item))
        .toList();

    return PacingSummary(
      totalSentences: json['total_sentences'] as int,
      averageWpm: (json['average_wpm'] as num).toDouble(),
      averageDeviation: (json['average_deviation'] as num).toDouble(),
      categoryDistribution: Map<String, int>.from(json['category_distribution']),
      consistencyScore: (json['consistency_score'] as num).toDouble(),
      pacingOverTime: pacingOverTimeList,
    );
  }
}

class PacingReport {
  final String sessionId;
  final double sessionDuration;
  final int totalSentencesAnalyzed;
  final PacingSummary summary;

  PacingReport({
    required this.sessionId,
    required this.sessionDuration,
    required this.totalSentencesAnalyzed,
    required this.summary,
  });

  factory PacingReport.fromJson(Map<String, dynamic> json) {
    return PacingReport(
      sessionId: json['session_id'] as String,
      sessionDuration: (json['session_duration'] as num).toDouble(),
      totalSentencesAnalyzed: json['total_sentences_analyzed'] as int,
      summary: PacingSummary.fromJson(json['summary']),
    );
  }
}
