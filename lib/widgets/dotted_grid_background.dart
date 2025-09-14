import 'package:flutter/material.dart';

class DottedGridBackground extends StatelessWidget {
  final Widget child;
  final double dotSize;
  final double spacing;
  final Color dotColor;

  const DottedGridBackground({
    super.key,
    required this.child,
    this.dotSize = 1.0,
    this.spacing = 20.0,
    this.dotColor = const Color(0xFFE0E0E0),
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CustomPaint(
          painter: DottedGridPainter(
            dotSize: dotSize,
            spacing: spacing,
            dotColor: dotColor,
          ),
          child: Container(),
        ),
        child,
      ],
    );
  }
}

class DottedGridPainter extends CustomPainter {
  final double dotSize;
  final double spacing;
  final Color dotColor;

  DottedGridPainter({
    required this.dotSize,
    required this.spacing,
    required this.dotColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    // Calculate the number of dots that fit in the width and height
    final dotsHorizontal = (size.width / spacing).ceil();
    final dotsVertical = (size.height / spacing).ceil();

    // Draw the dots
    for (int i = 0; i <= dotsHorizontal; i++) {
      for (int j = 0; j <= dotsVertical; j++) {
        final x = i * spacing;
        final y = j * spacing;

        // Only draw dots that are within the canvas bounds
        if (x <= size.width && y <= size.height) {
          canvas.drawCircle(
            Offset(x, y),
            dotSize / 2,
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(DottedGridPainter oldDelegate) {
    return oldDelegate.dotSize != dotSize ||
        oldDelegate.spacing != spacing ||
        oldDelegate.dotColor != dotColor;
  }
}