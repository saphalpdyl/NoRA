import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:http/http.dart' as http;

class HapticTrigger {
  final String pattern;
  final String severity;
  final double timestamp;
  final String? message;

  HapticTrigger({
    required this.pattern,
    required this.severity,
    required this.timestamp,
    this.message,
  });

  factory HapticTrigger.fromJson(Map<String, dynamic> json) {
    return HapticTrigger(
      pattern: json['pattern'] as String,
      severity: json['severity'] as String,
      timestamp: (json['timestamp'] as num).toDouble(),
      message: json['message'] as String?,
    );
  }
}

class KeypointAnalysis {
  final bool covered;
  final double coverageScore;
  final double requiredCoverage;
  final double flexibleCoverage;
  final double timeRemaining;
  final bool timePressure;
  final double timeElapsed;
  final double timeBudget;
  final String intent;

  KeypointAnalysis({
    required this.covered,
    required this.coverageScore,
    required this.requiredCoverage,
    required this.flexibleCoverage,
    required this.timeRemaining,
    required this.timePressure,
    required this.timeElapsed,
    required this.timeBudget,
    required this.intent,
  });

  factory KeypointAnalysis.fromJson(Map<String, dynamic> json) {
    return KeypointAnalysis(
      covered: json['covered'] as bool,
      coverageScore: (json['coverage_score'] as num).toDouble(),
      requiredCoverage: (json['required_coverage'] as num).toDouble(),
      flexibleCoverage: (json['flexible_coverage'] as num).toDouble(),
      timeRemaining: (json['time_remaining'] as num).toDouble(),
      timePressure: json['time_pressure'] as bool,
      timeElapsed: (json['time_elapsed'] as num).toDouble(),
      timeBudget: (json['time_budget'] as num).toDouble(),
      intent: json['intent'] as String,
    );
  }
}

class TranscriptionMessage {
  final String type;
  final String text;
  final bool isFinal;
  final double confidence;
  final String sessionId;
  final double timestamp;
  final List<HapticTrigger>? hapticTriggers;
  final double? progressPct;
  final KeypointAnalysis? keypointAnalysis;
  final double? adaptiveDelayUsed;
  final bool? onTrack;

  // Time limit related fields
  final double? elapsedTime;
  final double? remainingTime;
  final double? timeLimit;
  final String? warningType;

  TranscriptionMessage({
    required this.type,
    required this.text,
    required this.isFinal,
    required this.confidence,
    required this.sessionId,
    required this.timestamp,
    this.hapticTriggers,
    this.progressPct,
    this.keypointAnalysis,
    this.adaptiveDelayUsed,
    this.onTrack,
    this.elapsedTime,
    this.remainingTime,
    this.timeLimit,
    this.warningType,
  });

  factory TranscriptionMessage.fromJson(Map<String, dynamic> json) {
    List<HapticTrigger>? triggers;
    if (json['haptic_triggers'] != null) {
      triggers = (json['haptic_triggers'] as List)
          .map((t) => HapticTrigger.fromJson(t))
          .toList();
    }

    double? progressPct;
    // Handle progress from alignment_update (for older messages)
    if (json['alignment_update'] != null) {
      progressPct = (json['alignment_update']['progress_pct'] as num?)?.toDouble();
    }
    // Handle progress directly from the message (for DELAYED_SENTENCE_COMPLETE)
    else if (json['progress'] != null) {
      progressPct = (json['progress'] as num).toDouble();
    }

    KeypointAnalysis? keypointAnalysis;
    if (json['keypoint_analysis'] != null) {
      keypointAnalysis = KeypointAnalysis.fromJson(json['keypoint_analysis']);
    }

    return TranscriptionMessage(
      type: json['type'] as String,
      text: json['text'] as String? ?? '',
      isFinal: json['is_final'] as bool? ?? (json['type'] == 'DELAYED_SENTENCE_COMPLETE'),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      sessionId: json['session_id'] as String,
      timestamp: (json['timestamp'] as num).toDouble(),
      hapticTriggers: triggers,
      progressPct: progressPct,
      keypointAnalysis: keypointAnalysis,
      adaptiveDelayUsed: (json['adaptive_delay_used'] as num?)?.toDouble(),
      onTrack: json['on_track'] as bool?,
      elapsedTime: (json['elapsed_time'] as num?)?.toDouble(),
      remainingTime: (json['remaining_time'] as num?)?.toDouble(),
      timeLimit: (json['time_limit'] as num?)?.toDouble(),
      warningType: json['warning_type'] as String?,
    );
  }
}

class WebSocketService {
  WebSocketChannel? _channel;
  StreamController<TranscriptionMessage>? _messageController;
  bool _isConnected = false;
  String? _sessionId;
  String? _baseUrl;

  Stream<TranscriptionMessage> get messageStream => _messageController!.stream;
  bool get isConnected => _isConnected;
  String? get sessionId => _sessionId;

  /// Create session and connect to WebSocket
  Future<bool> connect(String backendUrl, {String? speakerId, String? referenceTranscriptId}) async {
    try {
      _baseUrl = backendUrl.replaceFirst('ws://', 'http://').replaceFirst('ws://', 'https://');
      
      
      // Step 1: Create session via REST API
      final sessionResponse = await http.post(
        Uri.parse('$_baseUrl/api/v1/sessions'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'speaker_id': speakerId ?? 'flutter_user',
          'reference_transcript_id': referenceTranscriptId ?? 'default',
        }),
      );

      if (sessionResponse.statusCode != 200) {
        print('Failed to create session: ${sessionResponse.statusCode}');
        return false;
      }

      final sessionData = json.decode(sessionResponse.body);
      _sessionId = sessionData['session_id'];
      final wsUrl = sessionData['ws_url'];
      
      // Step 2: Connect to WebSocket using provided URL
      print("LOGGER: Connecting to $wsUrl");
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));

      // Initialize message stream controller
      _messageController = StreamController<TranscriptionMessage>.broadcast();

      // Listen for incoming messages
      _channel!.stream.listen(
        (message) {
          try {
            final data = json.decode(message);
            print("DATA IS: $data");
            
            if (data['type'] == 'transcription' ||
                data['type'] == 'ASR_SENTENCE' ||
                data['type'] == 'DELAYED_SENTENCE_COMPLETE' ||
                data['type'] == 'TIME_WARNING' ||
                data['type'] == 'TIME_LIMIT_EXCEEDED') {
              final transcriptionMessage = TranscriptionMessage.fromJson(data);
              _messageController!.add(transcriptionMessage);
            } else if (data['type'] == 'error') {
              print('Backend error: ${data['message']}');
            }
          } catch (e) {
            print('Error parsing message: $e');
          }
        },
        onError: (error) {
          print('WebSocket error: $error');
          _isConnected = false;
        },
        onDone: () {
          print('WebSocket connection closed');
          _isConnected = false;
        },
      );

      _isConnected = true;
      return true;
    } catch (e) {
      print('Failed to connect: $e');
      _isConnected = false;
      return false;
    }
  }

  /// Send raw PCM audio bytes to backend
  void sendAudioChunk(Uint8List audioData) {
    if (_isConnected && _channel != null) {
      try {
        // Send raw PCM audio bytes as binary WebSocket frame
        _channel!.sink.add(audioData);
      } catch (e) {
        print('Error sending audio chunk: $e');
      }
    }
  }

  /// End session via REST API
  Future<void> endSession() async {
    if (_sessionId != null && _baseUrl != null) {
      try {
        await http.post(
          Uri.parse('$_baseUrl/api/v1/sessions/$_sessionId/end'),
          headers: {'Content-Type': 'application/json'},
        );
      } catch (e) {
        print('Error ending session: $e');
      }
    }
  }

  /// Disconnect from WebSocket
  Future<void> disconnect() async {
    try {
      _isConnected = false;
      
      await _channel?.sink.close(status.normalClosure);
      _channel = null;

      await _messageController?.close();
      _messageController = null;
      
      _sessionId = null;
    } catch (e) {
      print('Error disconnecting: $e');
    }
  }

  /// Dispose of resources
  void dispose() {
    disconnect();
  }
}
