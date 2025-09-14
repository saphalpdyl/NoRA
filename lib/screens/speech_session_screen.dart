import 'dart:async';
import 'package:flutter/material.dart';
import '../services/audio_service.dart';
import '../services/websocket_service.dart';
import '../services/haptic_service.dart';
import '../services/http_service.dart';
import '../widgets/radial_visualizer.dart';
import 'results_screen.dart';

class BuzzEvent {
  final DateTime timestamp;
  final String reason;
  final String icon;

  BuzzEvent({
    required this.timestamp,
    required this.reason,
    required this.icon,
  });
}

class SpeechSessionScreen extends StatefulWidget {
  final String backendUrl;
  final String? referenceTranscript;

  const SpeechSessionScreen({
    super.key,
    required this.backendUrl,
    this.referenceTranscript,
  });

  @override
  State<SpeechSessionScreen> createState() => _SpeechSessionScreenState();
}

class _SpeechSessionScreenState extends State<SpeechSessionScreen>
    with TickerProviderStateMixin {
  final AudioService _audioService = AudioService();
  final WebSocketService _webSocketService = WebSocketService();
  final HapticService _hapticService = HapticService();
  late final HttpService _httpService;


  bool _isRecording = false;
  bool _isConnected = false;
  String _status = 'Ready to start';
  String _streamingMessage = "";
  StreamSubscription? _audioSubscription;
  StreamSubscription? _messageSubscription;

  // Enhanced state for guidance
  String? _guidanceMessage;

  // Buzz event history
  final List<BuzzEvent> _buzzHistory = [];

  // Time limit tracking
  double? _totalTimeLimit;
  double? _totalElapsedTime;
  double? _totalRemainingTime;

  // Fixed timer: 1 minute and 18 seconds = 78 seconds
  static const int _fixedTimerSeconds = 78;
  Timer? _countdownTimer;
  int _remainingSeconds = _fixedTimerSeconds;
  double get _timerProgress => (_fixedTimerSeconds - _remainingSeconds) / _fixedTimerSeconds;

  late AnimationController _pulseController;
  late AnimationController _textOpacityController;
  late Animation<double> _textOpacityAnimation;

  @override
  void initState() {
    super.initState();
    _httpService = HttpService(baseUrl: widget.backendUrl);
    _initializeAnimations();
    _connectToBackend();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );

    _textOpacityController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _textOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textOpacityController,
      curve: Curves.easeInOut,
    ));
  }


  Future<void> _connectToBackend() async {
    setState(() {
      _status = 'Connecting to backend...';
    });

    final connected = await _webSocketService.connect(
      widget.backendUrl,
      referenceTranscriptId: widget.referenceTranscript != null ? 'custom' : 'default',
    );
    
    if (connected) {
      setState(() {
        _isConnected = true;
        _status = 'Connected - Ready to record';
      });

      // Listen for messages from backend
      _messageSubscription = _webSocketService.messageStream.listen(
        (message) {
          _handleMessage(message);
        },
      );
    } else {
      setState(() {
        _status = 'Failed to connect to backend';
      });
      _showErrorDialog('Connection Error', 'Failed to connect to the backend server.');
    }
  }

  void _handleMessage(TranscriptionMessage message) {
    // Handle haptic feedback if present
    if (message.hapticTriggers != null && message.hapticTriggers!.isNotEmpty) {
      // Filter out pacing events from haptic feedback but keep time warnings
      final nonPacingTriggers = message.hapticTriggers!.where((trigger) {
        final pacingPatterns = {
          'off_track',
          'back_on_track',
          'urgent_cover_key_points',
          'gentle_redirect',
          'time_to_move_on',
          'ahead_of_schedule',
          'on_track_good_pace',
          'missing_key_concepts',
          'progress_25',
          'progress_50',
          'progress_75',
          'progress_100',
        };
        return !pacingPatterns.contains(trigger.pattern);
      }).toList();

      // Only provide haptic feedback for non-pacing events (like time warnings)
      if (nonPacingTriggers.isNotEmpty) {
        _hapticService.provideFeedback(nonPacingTriggers);
      }

      // Extract guidance message from haptic triggers
      String? guidance;
      for (final trigger in message.hapticTriggers!) {
        if (trigger.message != null) {
          guidance = trigger.message;
        }

        print("TRIGGER MESSAGE: ${trigger.message}");

        // Add buzz event to history (keep all events for visual display)
        if (trigger.pattern == 'progress_100') {
          _stopRecording();
        }
        
        final message = switch (trigger.pattern) {
          'off_track' => 'Off track',
          'back_on_track' => 'Back on track',
          'progress_25' => 'Progress 25%',
          'progress_50' => 'Progress 50%',
          'progress_75' => 'Progress 75%',
          'progress_100' => 'Progress 100%',
          'urgent_cover_key_points' => 'Urgent cover key points',
          'gentle_redirect' => 'Gentle redirect',
          'time_to_move_on' => 'Time to move on',
          'ahead_of_schedule' => 'Ahead of schedule',
          'on_track_good_pace' => 'On track good pace',
          'missing_key_concepts' => 'Missing key concepts',
          'time_warning_30s' => 'Time warning 30s',
          'time_warning_10s' => 'Time warning 10s',
          'time_limit_exceeded' => 'Time limit exceeded',
          'pace_adjustment' => trigger.message ?? "Adjust pace",
          'speed_up' => 'Speed up',
          'slow_down' => 'Slow down',
          _ => 'Default',
        };
        _addBuzzEvent(trigger.pattern, message);
        _hapticService.provideFeedback([trigger]);

        // Check for various trigger types for visual feedback (keep visual indicators)
        if (trigger.pattern == 'off_track' || trigger.pattern == 'urgent_cover_key_points') {
          _showOffTrackIndicator();
        } else if (trigger.pattern == 'ahead_of_schedule' || trigger.pattern == 'on_track_good_pace') {
          _showPositiveIndicator();
        }
      }

      if (guidance != null) {
        _guidanceMessage = guidance;
      }
    }

    // Handle time warnings and limits
    if (message.type == 'TIME_WARNING') {
      setState(() {
        _totalElapsedTime = message.elapsedTime;
        _totalRemainingTime = message.remainingTime;
        _totalTimeLimit = message.timeLimit;
      });

      if (message.warningType == '30_second_warning') {
        _showTimeWarning('30 seconds remaining!', Colors.orange);
      } else if (message.warningType == '10_second_warning') {
        _showTimeWarning('10 seconds remaining!', Colors.red);
      }
    } else if (message.type == 'TIME_LIMIT_EXCEEDED') {
      setState(() {
        _totalElapsedTime = message.elapsedTime;
        _totalTimeLimit = message.timeLimit;
        _isRecording = false;
        _status = 'Time limit exceeded - Session ended';
      });

      _showTimeLimitExceeded();
      _handleTimeoutStop();
    }

    // Update UI based on message
    setState(() {
      // Update total time tracking
      if (message.elapsedTime != null) {
        _totalElapsedTime = message.elapsedTime;
      }
      if (message.remainingTime != null) {
        _totalRemainingTime = message.remainingTime;
      }
      if (message.timeLimit != null) {
        _totalTimeLimit = message.timeLimit;
      }

      // Update status for live transcription
      if (!message.isFinal && message.type != 'DELAYED_SENTENCE_COMPLETE' && message.type != 'TIME_WARNING' && message.type != 'TIME_LIMIT_EXCEEDED') {
        _status = 'Listening';
        if (_streamingMessage != message.text) {
          _streamingMessage = message.text;
          // Animate text opacity when message changes
          _textOpacityController.reset();
          _textOpacityController.forward();
        }
      }
    });
  }


  Color _getTotalTimeColor() {
    if (_totalTimeLimit == null || _totalRemainingTime == null) {
      return Colors.blue;
    }

    final remainingRatio = _totalRemainingTime! / _totalTimeLimit!;

    if (remainingRatio > 0.3) {
      return Colors.green;
    } else if (remainingRatio > 0.1) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  void _showOffTrackIndicator() {
    _showColoredIndicator(
      Colors.red,
      _guidanceMessage ?? 'Off Track',
    );
  }

  void _showPositiveIndicator() {
    _showColoredIndicator(
      Colors.green,
      _guidanceMessage ?? 'Good Pace!',
    );
  }

  void _showColoredIndicator(Color color, String message) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Container(
        color: color.withOpacity(0.3),
        // child: Center(
        //   child: Text(
        //     message,
        //     style: const TextStyle(
        //       color: Colors.white,
        //       fontSize: 24,
        //       fontWeight: FontWeight.bold,
        //     ),
        //     textAlign: TextAlign.center,
        //   ),
        // ),
      ),
    );

    // Auto-dismiss after 2 seconds
    Timer(const Duration(seconds: 2), () {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    });
  }

  void _showTimeWarning(String message, Color color) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Container(
        color: color.withOpacity(0.4),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.timer,
                color: Colors.white,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              if (_totalRemainingTime != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${_totalRemainingTime!.toStringAsFixed(0)}s remaining',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    // Auto-dismiss after 3 seconds
    Timer(const Duration(seconds: 3), () {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    });
  }

  void _showTimeLimitExceeded() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Container(
        color: Colors.red.withOpacity(0.5),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.timer_off,
                color: Colors.white,
                size: 64,
              ),
              const SizedBox(height: 16),
              const Text(
                'TIME LIMIT EXCEEDED',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Session ended automatically',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _navigateToResults();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text(
                  'View Results',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleTimeoutStop() async {
    await _audioService.stopRecording();
    await _audioSubscription?.cancel();
    _audioSubscription = null;

    _pulseController.stop();
    _pulseController.reset();

    // End session on backend
    await _webSocketService.endSession();

    // Send raw audio data for analysis even on timeout
    if (_webSocketService.sessionId != null) {
      final audioData = _audioService.getRawAudioData();

      if (audioData.isNotEmpty) {
        await _httpService.uploadAudioForAnalysis(
          _webSocketService.sessionId!,
          audioData,
        );

        // Clear audio chunks from memory
        _audioService.clearRecordedData();
      }
    }
  }

  void _navigateToResults() {
    if (_webSocketService.sessionId != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultsScreen(
            sessionId: _webSocketService.sessionId!,
            backendUrl: widget.backendUrl,
          ),
        ),
      );
    }
  }

  Future<void> _startRecording() async {
    if (!_isConnected) {
      _showErrorDialog('Not Connected', 'Please wait for backend connection.');
      return;
    }

    final hasPermission = await _audioService.hasPermission();
    if (!hasPermission) {
      final granted = await _audioService.requestPermission();
      if (!granted) {
        _showErrorDialog('Permission Denied', 'Microphone permission is required.');
        return;
      }
    }

    final started = await _audioService.startRecording();
    if (started) {
      setState(() {
        _isRecording = true;
        _status = 'Recording';
      });

      _pulseController.repeat(reverse: true);

      // Start countdown timer
      _startCountdownTimer();

      // Session is already started during connection

      // Stream audio data to backend
      _audioSubscription = _audioService.audioStream.listen(
        (audioChunk) {
          _webSocketService.sendAudioChunk(audioChunk);
        },
      );
    } else {
      _showErrorDialog('Recording Error', 'Failed to start audio recording.');
    }
  }

  Future<void> _stopRecording() async {
    await _audioService.stopRecording();
    await _audioSubscription?.cancel();
    _audioSubscription = null;

    _pulseController.stop();
    _pulseController.reset();

    // Stop countdown timer
    _stopCountdownTimer();

    setState(() {
      _isRecording = false;
      _status = 'Processing results...';
    });


    // End session on backend
    await _webSocketService.endSession();

    // Send raw audio data for analysis
    FullTranscriptAnalysis? transcriptAnalysis;
    if (_webSocketService.sessionId != null) {
      setState(() {
        _status = 'Preparing audio data...';
      });

      final audioData = _audioService.getRawAudioData();

      if (audioData.isNotEmpty) {
        setState(() {
          _status = 'Analyzing complete audio...';
        });

        transcriptAnalysis = await _httpService.uploadAudioForAnalysis(
          _webSocketService.sessionId!,
          audioData,
        );

        // Clear audio chunks from memory
        _audioService.clearRecordedData();
      }
    }

    // Navigate to results screen
    if (_webSocketService.sessionId != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultsScreen(
            sessionId: _webSocketService.sessionId!,
            backendUrl: widget.backendUrl,
            transcriptAnalysis: transcriptAnalysis,
          ),
        ),
      );
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _startCountdownTimer() {
    _remainingSeconds = _fixedTimerSeconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _remainingSeconds--;
      });

      // Auto-stop recording when timer reaches 0
      if (_remainingSeconds <= 0) {
        _stopRecording();
      }
    });
  }

  void _stopCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _addBuzzEvent(String pattern, String reason) {
    setState(() {
      _buzzHistory.add(BuzzEvent(
        timestamp: DateTime.now(),
        reason: reason,
        icon: _getIconForPattern(pattern),
      ));

      // Keep only the last 10 events
      if (_buzzHistory.length > 10) {
        _buzzHistory.removeAt(0);
      }
    });
  }

  String _getIconForPattern(String pattern) {
    switch (pattern) {
      case 'off_track':
      case 'urgent_cover_key_points':
        return '⚠️';
      case 'ahead_of_schedule':
      case 'on_track_good_pace':
        return '✅';
      case 'slow_down':
        return '🐌';
      case 'speed_up':
        return '🏃';
      case 'pace_adjustment':
        return '🏃';
      default:
        print('Unknown pattern: $pattern');
        return '📢';
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp).inSeconds;

    if (diff < 60) {
      return '${diff}s';
    } else {
      final minutes = diff ~/ 60;
      return '${minutes}m';
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pulseController.dispose();
    _textOpacityController.dispose();
    _audioSubscription?.cancel();
    _messageSubscription?.cancel();
    _audioService.dispose();
    _webSocketService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if ( _buzzHistory.length < 3 ) ...[
                const Expanded(
                  child: SizedBox(),
                ),
              ],
              
              // Connection status
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _isConnected ? Colors.green.shade100 : Colors.red.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isConnected ? Icons.wifi : Icons.wifi_off,
                      color: _isConnected ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isConnected ? 'Connected' : 'Disconnected',
                      style: TextStyle(
                        color: _isConnected ? Colors.green.shade800 : Colors.red.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
        
              // Minimal Timer Display
              if (_isRecording) ...[
                Column(
                  children: [
                    // Time display
                    Text(
                      _formatTime(_remainingSeconds),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                        color: _remainingSeconds <= 10 ? Colors.red.shade600 : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Minimal progress bar
                    Container(
                      width: double.infinity,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: _timerProgress,
                        child: Container(
                          decoration: BoxDecoration(
                            color: _remainingSeconds <= 10 ? Colors.red.shade500 : Colors.blue.shade500,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
        
              // Recording interface - Radial visualizer when recording, button when not
              if (_isRecording) ...[
                // Radial audio visualizer with stop button in center
                AnimatedRadialVisualizer(
                  audioStream: _audioService.audioStream,
                  size: 200,
                  color: Colors.black,
                  onTap: _stopRecording,
                  center: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.transparent,
                    ),
                    child: const Icon(
                      Icons.stop,
                      size: 48,
                      color: Colors.black,
                    ),
                  ),
                ),
              ] else ...[
                // Start recording button
                GestureDetector(
                  onTap: _startRecording,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.black,
                        width: 3,
                      ),
                    ),
                    child: const Icon(
                      Icons.mic,
                      size: 48,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],

              // Buzz History
              if (_isRecording && _buzzHistory.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Feedback',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...(_buzzHistory.reversed.take(8).map((event) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Text(
                              event.icon,
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                event.reason,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              _formatTimestamp(event.timestamp),
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ))),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Status text
              Text(
                _status,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),

              if (_streamingMessage.isNotEmpty) ...[
                AnimatedBuilder(
                  animation: _textOpacityAnimation,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _textOpacityAnimation.value,
                      child: Text(
                        _streamingMessage,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  },
                ),
              ],
        
              // Expanded spacer
              const Expanded(
                child: SizedBox(),
              ),
        
              // Instructions
              if (!_isRecording) ...[
                const Text(
                  'Tap the microphone to start your speech practice.\nYou\'ll receive haptic feedback for progress and guidance.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ] else ...[
                const Text(
                  'Speak clearly into your microphone.\nYou\'ll feel vibrations for feedback.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
