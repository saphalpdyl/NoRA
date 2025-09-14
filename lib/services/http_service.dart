import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/pacing_report.dart';

class KeypointDetail {
  final int index;
  final String intent;
  final List<String> content;
  final List<String> keyConcepts;
  final List<String> requiredConcepts;
  final List<String> flexibleConcepts;
  final double coverageScore;
  final double timeBudget;
  final int complexityScore;

  KeypointDetail({
    required this.index,
    required this.intent,
    required this.content,
    required this.keyConcepts,
    required this.requiredConcepts,
    required this.flexibleConcepts,
    required this.coverageScore,
    required this.timeBudget,
    required this.complexityScore,
  });

  factory KeypointDetail.fromJson(Map<String, dynamic> json) {
    return KeypointDetail(
      index: json['index'] as int,
      intent: json['intent'] as String,
      content: List<String>.from(json['content'] as List? ?? []),
      keyConcepts: List<String>.from(json['key_concepts'] as List? ?? []),
      requiredConcepts: List<String>.from(json['required_concepts'] as List? ?? []),
      flexibleConcepts: List<String>.from(json['flexible_concepts'] as List? ?? []),
      coverageScore: (json['coverage_score'] as num).toDouble(),
      timeBudget: (json['time_budget'] as num).toDouble(),
      complexityScore: json['complexity_score'] as int,
    );
  }
}

class OverallCoverage {
  final double averageCoverage;
  final int wellCoveredPoints;
  final int poorlyCoveredPoints;
  final int totalPoints;
  final List<double> coverageScores;

  OverallCoverage({
    required this.averageCoverage,
    required this.wellCoveredPoints,
    required this.poorlyCoveredPoints,
    required this.totalPoints,
    required this.coverageScores,
  });

  factory OverallCoverage.fromJson(Map<String, dynamic> json) {
    return OverallCoverage(
      averageCoverage: (json['average_coverage'] as num).toDouble(),
      wellCoveredPoints: json['well_covered_points'] as int,
      poorlyCoveredPoints: json['poorly_covered_points'] as int,
      totalPoints: json['total_points'] as int,
      coverageScores: List<double>.from(
        (json['coverage_scores'] as List).map((score) => (score as num).toDouble())
      ),
    );
  }
}

class AdaptiveTiming {
  final double averagePauseTime;
  final int timingSamples;

  AdaptiveTiming({
    required this.averagePauseTime,
    required this.timingSamples,
  });

  factory AdaptiveTiming.fromJson(Map<String, dynamic> json) {
    return AdaptiveTiming(
      averagePauseTime: (json['average_pause_time'] as num).toDouble(),
      timingSamples: json['timing_samples'] as int,
    );
  }
}

class KeypointCoverageReport {
  final String sessionId;
  final double sessionDuration;
  final int totalKeypoints;
  final OverallCoverage overallCoverage;
  final AdaptiveTiming adaptiveTiming;
  final List<KeypointDetail> keypointDetails;

  KeypointCoverageReport({
    required this.sessionId,
    required this.sessionDuration,
    required this.totalKeypoints,
    required this.overallCoverage,
    required this.adaptiveTiming,
    required this.keypointDetails,
  });

  factory KeypointCoverageReport.fromJson(Map<String, dynamic> json) {
    return KeypointCoverageReport(
      sessionId: json['session_id'] as String,
      sessionDuration: (json['session_duration'] as num).toDouble(),
      totalKeypoints: json['total_keypoints'] as int,
      overallCoverage: OverallCoverage.fromJson(json['overall_coverage']),
      adaptiveTiming: AdaptiveTiming.fromJson(json['adaptive_timing']),
      keypointDetails: (json['keypoint_details'] as List)
          .map((item) => KeypointDetail.fromJson(item))
          .toList(),
    );
  }
} 

class SessionSummary {
  final double accuracy;
  final int skipped;
  final double pacing;
  final String feedback;
  final double durationSeconds;
  final int totalSentences;
  final int coveredSentences;

  SessionSummary({
    required this.accuracy,
    required this.skipped,
    required this.pacing,
    required this.feedback,
    required this.durationSeconds,
    required this.totalSentences,
    required this.coveredSentences,
  });

  factory SessionSummary.fromJson(Map<String, dynamic> json) {
    final coverageSummary = json['coverage_summary'] as Map<String, dynamic>;
    final performanceMetrics = json['performance_metrics'] as Map<String, dynamic>;

    return SessionSummary(
      accuracy: (performanceMetrics['average_confidence'] as num).toDouble(),
      skipped: coverageSummary['skipped_sentences'] as int,
      pacing: 1.0, // Calculate from duration if needed
      feedback: 'Session completed successfully', // Generate based on metrics
      durationSeconds: (json['duration_seconds'] as num).toDouble(),
      totalSentences: coverageSummary['total_sentences'] as int,
      coveredSentences: coverageSummary['covered_sentences'] as int,
    );
  }
}

class FullTranscriptAnalysis {
  final String fullTranscript;
  final List<TranscriptMistake> mistakes;
  final double overallAccuracy;
  final String summary;

  FullTranscriptAnalysis({
    required this.fullTranscript,
    required this.mistakes,
    required this.overallAccuracy,
    required this.summary,
  });

  factory FullTranscriptAnalysis.fromJson(Map<String, dynamic> json) {
    return FullTranscriptAnalysis(
      fullTranscript: json['full_transcript'] as String,
      mistakes: (json['mistakes'] as List)
          .map((mistake) => TranscriptMistake.fromJson(mistake))
          .toList(),
      overallAccuracy: (json['overall_accuracy'] as num).toDouble(),
      summary: json['summary'] as String,
    );
  }
}

class TranscriptMistake {
  final String type;
  final String original;
  final String expected;
  final int position;
  final String severity;
  final String description;
  final String? highlightColor;

  TranscriptMistake({
    required this.type,
    required this.original,
    required this.expected,
    required this.position,
    required this.severity,
    required this.description,
    this.highlightColor,
  });

  factory TranscriptMistake.fromJson(Map<String, dynamic> json) {
    return TranscriptMistake(
      type: json['type'] as String,
      original: json['original'] as String,
      expected: json['expected'] as String,
      position: json['position'] as int,
      severity: json['severity'] as String,
      description: json['description'] as String,
      highlightColor: json['highlight_color'] as String?,
    );
  }
}

class HttpService {
  final String baseUrl;
  final Duration timeout;

  HttpService({
    required this.baseUrl,
    this.timeout = const Duration(seconds: 30),
  });

  /// Fetch session report from the backend
  Future<SessionSummary?> getSessionSummary(String sessionId) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/sessions/$sessionId/report');
      
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(timeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return SessionSummary.fromJson(data);
      } else {
        print('Failed to fetch session summary: ${response.statusCode}');
        print('Response body: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error fetching session summary: $e');
      return null;
    }
  }

  /// Upload reference transcript (if supported by backend)
  Future<bool> uploadReferenceTranscript(String transcript) async {
    try {
      final uri = Uri.parse('$baseUrl/reference-transcript');
      
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'transcript': transcript,
        }),
      ).timeout(timeout);

      return response.statusCode == 200;
    } catch (e) {
      print('Error uploading reference transcript: $e');
      return false;
    }
  }

  /// Fetch pacing report from the backend
  Future<PacingReport?> getPacingReport(String sessionId) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/sessions/$sessionId/pacing-report');
      print('Making request to: $uri');
      
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(timeout);

      print('Response status code: ${response.statusCode}');
      print('Response headers: ${response.headers}');

      if (response.statusCode == 200) {
        print('Response body: ${response.body}');
        final data = json.decode(response.body);
        print('Parsed JSON data: $data');
        return PacingReport.fromJson(data);
      } else {
        print('Failed to fetch pacing report: ${response.statusCode}');
        print('Response body: ${response.body}');
        return null;
      }
    } catch (e, stackTrace) {
      print('Error fetching pacing report: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }

  /// Fetch keypoint coverage report from the backend
  Future<KeypointCoverageReport?> getKeypointCoverageReport(String sessionId) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/sessions/$sessionId/keypoint-report');
      print('Making request to: $uri');

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(timeout);

      print('Response status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('Response body: ${response.body}');
        final data = json.decode(response.body);
        return KeypointCoverageReport.fromJson(data);
      } else {
        print('Failed to fetch keypoint coverage report: ${response.statusCode}');
        print('Response body: ${response.body}');
        return null;
      }
    } catch (e, stackTrace) {
      print('Error fetching keypoint coverage report: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }

  /// Upload raw audio data for AssemblyAI analysis
  Future<FullTranscriptAnalysis?> uploadAudioForAnalysis(String sessionId, List<int> audioData) async {
    try {
      final uri = Uri.parse('${baseUrl.replaceFirst("ws://", "http://")}/api/v1/sessions/$sessionId/upload-audio');
      print('Uploading raw audio data to: $uri (${audioData.length} bytes)');

      final request = http.MultipartRequest('POST', uri);

      // Add raw audio data as multipart file
      request.files.add(
        http.MultipartFile.fromBytes(
          'audio',
          audioData,
          filename: 'audio.pcm',
          contentType: MediaType('audio', 'pcm'),
        ),
      );

      final response = await request.send().timeout(timeout);
      final responseBody = await response.stream.bytesToString();

      print('Audio upload response status: ${response.statusCode}');
      print('Audio upload response: $responseBody');

      if (response.statusCode == 200) {
        final data = json.decode(responseBody);
        return FullTranscriptAnalysis.fromJson(data);
      } else {
        print('Failed to upload audio: ${response.statusCode}');
        print('Response body: $responseBody');
        return null;
      }
    } catch (e, stackTrace) {
      print('Error uploading raw audio data: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }

  /// Health check endpoint
  Future<bool> healthCheck() async {
    try {
      final uri = Uri.parse('$baseUrl/health');

      final response = await http.get(uri).timeout(timeout);

      return response.statusCode == 200;
    } catch (e) {
      print('Health check failed: $e');
      return false;
    }
  }
}
