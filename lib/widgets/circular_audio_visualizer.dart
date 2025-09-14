import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class CircularAudioVisualizer extends StatelessWidget {
  final List<double> audioData;
  final double radius;
  final double strokeWidth;
  final Color color;
  final Widget? center;
  final VoidCallback? onTap;

  const CircularAudioVisualizer({
    super.key,
    required this.audioData,
    this.radius = 60.0,
    this.strokeWidth = 4.0,
    this.color = Colors.red,
    this.center,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: radius * 2,
        height: radius * 2,
        child: CustomPaint(
          painter: CircularWaveformPainter(
            audioData: audioData,
            radius: radius,
            strokeWidth: strokeWidth,
            color: color,
          ),
          child: center,
        ),
      ),
    );
  }
}

class CircularWaveformPainter extends CustomPainter {
  final List<double> audioData;
  final double radius;
  final double strokeWidth;
  final Color color;

  CircularWaveformPainter({
    required this.audioData,
    required this.radius,
    required this.strokeWidth,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = radius - strokeWidth;

    print('Painting circular visualizer - size: $size, audioData.length: ${audioData.length}');

    if (audioData.isEmpty) {
      // Draw a simple circle when no audio data
      final paint = Paint()
        ..color = color.withOpacity(0.3)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke;

      canvas.drawCircle(center, baseRadius, paint);
      print('Drew empty circle with radius: $baseRadius');
      return;
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Number of bars around the circle
    const int barCount = 64;
    final angleStep = (2 * math.pi) / barCount;

    // Sample audio data evenly
    final samplesPerBar = math.max(1, audioData.length ~/ barCount);

    for (int i = 0; i < barCount; i++) {
      // Calculate average amplitude for this bar
      double amplitude = 0;
      int sampleStart = i * samplesPerBar;
      int sampleEnd = math.min(sampleStart + samplesPerBar, audioData.length);

      if (sampleEnd > sampleStart) {
        for (int j = sampleStart; j < sampleEnd; j++) {
          amplitude += audioData[j].abs();
        }
        amplitude /= (sampleEnd - sampleStart);
      }

      // Normalize amplitude and scale it
      final normalizedAmplitude = (amplitude / 32767.0).clamp(0.0, 1.0);
      final barHeight = normalizedAmplitude * 30; // Maximum bar extension

      // Calculate angle for this bar
      final angle = i * angleStep - math.pi / 2; // Start from top

      // Calculate start and end points
      final startRadius = baseRadius;
      final endRadius = baseRadius + barHeight;

      final startPoint = Offset(
        center.dx + startRadius * math.cos(angle),
        center.dy + startRadius * math.sin(angle),
      );

      final endPoint = Offset(
        center.dx + endRadius * math.cos(angle),
        center.dy + endRadius * math.sin(angle),
      );

      // Draw the bar
      canvas.drawLine(startPoint, endPoint, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CircularWaveformPainter oldDelegate) {
    return audioData != oldDelegate.audioData;
  }
}

class AnimatedCircularVisualizer extends StatefulWidget {
  final Stream<Uint8List>? audioStream;
  final double radius;
  final Color color;
  final Widget? center;
  final VoidCallback? onTap;

  const AnimatedCircularVisualizer({
    super.key,
    required this.audioStream,
    this.radius = 60.0,
    this.color = Colors.red,
    this.center,
    this.onTap,
  });

  @override
  State<AnimatedCircularVisualizer> createState() => _AnimatedCircularVisualizerState();
}

class _AnimatedCircularVisualizerState extends State<AnimatedCircularVisualizer> {
  List<double> _recentAudioData = [];
  static const int maxDataPoints = 512; // Keep recent samples for display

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

          print('Audio data received: ${bytes.length} bytes, ${samples.length} samples, total buffer: ${_recentAudioData.length}');
        }

        return CircularAudioVisualizer(
          audioData: _recentAudioData,
          radius: widget.radius,
          color: widget.color,
          center: widget.center,
          onTap: widget.onTap,
        );
      },
    );
  }
}