import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class RadialVisualizer extends StatelessWidget {
  final List<double> audioData;
  final double size;
  final Color color;
  final Widget? center;
  final VoidCallback? onTap;

  const RadialVisualizer({
    super.key,
    required this.audioData,
    this.size = 160.0,
    this.color = Colors.black,
    this.center,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(size, size),
              painter: RadialVisualizerPainter(
                audioData: audioData,
                color: color,
              ),
            ),
            if (center != null) center!,
          ],
        ),
      ),
    );
  }
}

class RadialVisualizerPainter extends CustomPainter {
  final List<double> audioData;
  final Color color;

  RadialVisualizerPainter({
    required this.audioData,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final innerRadius = radius * 0.4;

    // Always draw a base circle
    final basePaint = Paint()
      ..color = color.withOpacity(0.2)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, innerRadius, basePaint);

    if (audioData.isEmpty) {
      return;
    }

    // Number of bars around the circle
    const int barCount = 32;
    final angleStep = (2 * math.pi) / barCount;

    // Get recent audio samples for visualization
    final recentSamples = audioData.length > 128
        ? audioData.sublist(audioData.length - 128)
        : audioData;

    if (recentSamples.isEmpty) return;

    final samplesPerBar = math.max(1, recentSamples.length ~/ barCount);

    for (int i = 0; i < barCount; i++) {
      // Calculate RMS amplitude for this bar
      double rms = 0;
      int sampleStart = i * samplesPerBar;
      int sampleEnd = math.min(sampleStart + samplesPerBar, recentSamples.length);

      if (sampleEnd > sampleStart) {
        double sum = 0;
        for (int j = sampleStart; j < sampleEnd; j++) {
          sum += recentSamples[j] * recentSamples[j];
        }
        rms = math.sqrt(sum / (sampleEnd - sampleStart));
      }

      // Normalize and amplify the RMS value
      final normalizedRms = math.min(1.0, rms / 7000.0); // Adjust sensitivity
      final barHeight = normalizedRms * (radius - innerRadius) * 0.8;

      if (barHeight > 1.0) { // Only draw if there's meaningful amplitude
        // Calculate angle for this bar (start from top)
        final angle = i * angleStep - math.pi / 2;

        // Calculate bar endpoints
        final innerPoint = Offset(
          center.dx + innerRadius * math.cos(angle),
          center.dy + innerRadius * math.sin(angle),
        );

        final outerPoint = Offset(
          center.dx + (innerRadius + barHeight) * math.cos(angle),
          center.dy + (innerRadius + barHeight) * math.sin(angle),
        );

        // Create gradient paint for the bar
        final paint = Paint()
          ..shader = LinearGradient(
            colors: [
              color.withOpacity(0.8),
              color,
            ],
          ).createShader(Rect.fromPoints(innerPoint, outerPoint))
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round;

        // Draw the bar
        canvas.drawLine(innerPoint, outerPoint, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant RadialVisualizerPainter oldDelegate) {
    return audioData != oldDelegate.audioData;
  }
}

class AnimatedRadialVisualizer extends StatefulWidget {
  final Stream<Uint8List>? audioStream;
  final double size;
  final Color color;
  final Widget? center;
  final VoidCallback? onTap;

  const AnimatedRadialVisualizer({
    super.key,
    required this.audioStream,
    this.size = 160.0,
    this.color = Colors.black,
    this.center,
    this.onTap,
  });

  @override
  State<AnimatedRadialVisualizer> createState() => _AnimatedRadialVisualizerState();
}

class _AnimatedRadialVisualizerState extends State<AnimatedRadialVisualizer>
    with SingleTickerProviderStateMixin {
  List<double> _audioData = [];
  late AnimationController _animationController;

  static const int maxSamples = 2048;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 50),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Uint8List>(
      stream: widget.audioStream,
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          _processAudioData(snapshot.data!);
          _animationController.forward(from: 0);
        }

        return AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return RadialVisualizer(
              audioData: _audioData,
              size: widget.size,
              color: widget.color,
              center: widget.center,
              onTap: widget.onTap,
            );
          },
        );
      },
    );
  }

  void _processAudioData(Uint8List bytes) {
    final samples = <double>[];

    // Convert 16-bit PCM to double values
    for (int i = 0; i < bytes.length - 1; i += 2) {
      final sample = (bytes[i] | (bytes[i + 1] << 8));
      final signedSample = sample > 32767 ? sample - 65536 : sample;
      samples.add(signedSample.toDouble());
    }

    // Update audio data directly without setState since we're in build context
    _audioData.addAll(samples);

    // Keep only recent samples
    if (_audioData.length > maxSamples) {
      _audioData = _audioData.sublist(_audioData.length - maxSamples);
    }
  }
}