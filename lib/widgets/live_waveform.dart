import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class LiveWaveform extends StatelessWidget {
  final List<double> audioData;
  final double maxAmplitude;
  final Color color;
  final double height;

  const LiveWaveform({
    super.key,
    required this.audioData,
    this.maxAmplitude = 32767.0,
    this.color = Colors.blue,
    this.height = 100,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: WaveformPainter(
          audioData: audioData,
          maxAmplitude: maxAmplitude,
          color: color,
        ),
      ),
    );
  }
}

class WaveformPainter extends CustomPainter {
  final List<double> audioData;
  final double maxAmplitude;
  final Color color;

  WaveformPainter({
    required this.audioData,
    required this.maxAmplitude,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (audioData.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final centerY = size.height / 2;

    // Downsample audio data to fit screen width
    final samplesPerPixel = math.max(1, audioData.length ~/ size.width);
    final visibleSamples = <double>[];

    for (int i = 0; i < audioData.length; i += samplesPerPixel) {
      double sum = 0;
      int count = 0;
      for (int j = i; j < math.min(i + samplesPerPixel, audioData.length); j++) {
        sum += audioData[j].abs();
        count++;
      }
      visibleSamples.add(count > 0 ? sum / count : 0);
    }

    if (visibleSamples.isEmpty) return;

    // Draw waveform
    final stepX = size.width / visibleSamples.length;

    for (int i = 0; i < visibleSamples.length; i++) {
      final x = i * stepX;
      final normalizedValue = (visibleSamples[i] / maxAmplitude).clamp(0.0, 1.0);
      final amplitude = normalizedValue * centerY;

      // Draw bars from center
      canvas.drawLine(
        Offset(x, centerY - amplitude),
        Offset(x, centerY + amplitude),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return audioData != oldDelegate.audioData;
  }
}

class AnimatedWaveform extends StatefulWidget {
  final Stream<Uint8List>? audioStream;
  final Color color;
  final double height;

  const AnimatedWaveform({
    super.key,
    required this.audioStream,
    this.color = Colors.blue,
    this.height = 100,
  });

  @override
  State<AnimatedWaveform> createState() => _AnimatedWaveformState();
}

class _AnimatedWaveformState extends State<AnimatedWaveform> {
  List<double> _recentAudioData = [];
  static const int maxDataPoints = 1000; // Keep last 1000 samples for display

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Uint8List>(
      stream: widget.audioStream,
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          // Convert bytes to audio samples (assuming 16-bit PCM)
          final bytes = snapshot.data!;
          final samples = <double>[];

          for (int i = 0; i < bytes.length - 1; i += 2) {
            // Convert 16-bit PCM to double
            final sample = (bytes[i] | (bytes[i + 1] << 8));
            // Handle signed 16-bit values
            final signedSample = sample > 32767 ? sample - 65536 : sample;
            samples.add(signedSample.toDouble());
          }

          // Add new samples and maintain rolling buffer
          _recentAudioData.addAll(samples);
          if (_recentAudioData.length > maxDataPoints) {
            _recentAudioData = _recentAudioData.sublist(_recentAudioData.length - maxDataPoints);
          }
        }

        return LiveWaveform(
          audioData: _recentAudioData,
          color: widget.color,
          height: widget.height,
        );
      },
    );
  }
}