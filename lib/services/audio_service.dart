import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';

class AudioService {
  final AudioRecorder _recorder = AudioRecorder();
  StreamController<Uint8List>? _audioStreamController;
  Timer? _recordingTimer;
  bool _isRecording = false;
  List<Uint8List> _recordedChunks = [];

  Stream<Uint8List> get audioStream => _audioStreamController!.stream;
  bool get isRecording => _isRecording;

  /// Request microphone permission
  Future<bool> requestPermission() async {
    final status = await Permission.microphone.request();
    return status == PermissionStatus.granted;
  }

  /// Check if platform supports audio streaming
  bool _isPlatformSupported() {
    return Platform.isAndroid || Platform.isIOS;
  }

  /// Start recording audio and streaming chunks
  Future<bool> startRecording() async {
    try {
      // Check platform support
      if (!_isPlatformSupported()) {
        throw Exception('Audio streaming not supported on this platform. Please use Android or iOS.');
      }

      // Check if we have permission
      if (!await requestPermission()) {
        throw Exception('Microphone permission denied');
      }

      // Initialize stream controller and clear recorded chunks
      _audioStreamController = StreamController<Uint8List>.broadcast();
      _recordedChunks.clear();

      // Configure recording settings for streaming
      const streamConfig = RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000, // 16kHz sample rate for speech
        bitRate: 128000,
        numChannels: 1, // Mono audio
      );

      // Start recording to stream
      final stream = await _recorder.startStream(streamConfig);
      _isRecording = true;

      // Listen to the audio stream and forward chunks
      stream.listen(
        (data) {
          print('Audio chunk received: ${data.length} bytes');

          // Store chunks for later file creation
          _recordedChunks.add(data);

          if (_audioStreamController != null && !_audioStreamController!.isClosed) {
            _audioStreamController!.add(data);
          }
        },
        onError: (error) {
          print('Audio recording error: $error');
          stopRecording();
        },
        onDone: () {
          print('Audio recording stream ended');
          stopRecording();
        },
      );

      return true;
    } catch (e) {
      print('Failed to start recording: $e');
      _isRecording = false;
      return false;
    }
  }

  /// Stop recording audio
  Future<void> stopRecording() async {
    try {
      if (_isRecording) {
        await _recorder.stop();
        _isRecording = false;
        print('Recording stopped. ${_recordedChunks.length} chunks stored in memory.');
      }

      _recordingTimer?.cancel();
      _recordingTimer = null;

      await _audioStreamController?.close();
      _audioStreamController = null;
    } catch (e) {
      print('Error stopping recording: $e');
    }
  }

  /// Get raw audio data for upload to backend
  List<int> getRawAudioData() {
    if (_recordedChunks.isEmpty) {
      print('No audio chunks available');
      return [];
    }

    // Combine all PCM chunks into single byte array
    final List<int> allBytes = [];
    for (final chunk in _recordedChunks) {
      allBytes.addAll(chunk);
    }

    print('Raw audio data ready: ${allBytes.length} bytes');
    return allBytes;
  }


  /// Check if recording permission is granted
  Future<bool> hasPermission() async {
    final status = await Permission.microphone.status;
    return status == PermissionStatus.granted;
  }

  /// Clear recorded chunks from memory
  void clearRecordedData() {
    _recordedChunks.clear();
    print('Audio chunks cleared from memory');
  }

  /// Dispose of resources
  void dispose() {
    stopRecording();
    _recorder.dispose();
  }
}
