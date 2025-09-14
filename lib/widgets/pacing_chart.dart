import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/pacing_report.dart';

class PacingChart extends StatefulWidget {
  final PacingReport pacingReport;

  const PacingChart({super.key, required this.pacingReport});

  @override
  State<PacingChart> createState() => _PacingChartState();
}

class _PacingChartState extends State<PacingChart> {
  int? touchedIndex;

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'optimal':
        return Colors.green;
      case 'slightly_slow':
        return Colors.yellow.shade700;
      case 'too_slow':
        return Colors.orange;
      case 'too_fast':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatCategory(String category) {
    return category.replaceAll('_', ' ').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.pacingReport.summary.pacingOverTime;
    final expectedWpm = 150.0;

    // Create chart data points
    final spots = data.asMap().entries.map((entry) {
      final index = entry.key;
      final point = entry.value;
      return FlSpot(index.toDouble(), point.actualWpm);
    }).toList();

    // Create expected WPM line
    final expectedSpots = data.asMap().entries.map((entry) {
      final index = entry.key;
      return FlSpot(index.toDouble(), expectedWpm);
    }).toList();

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: Colors.purple.shade200,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.timeline,
                    color: Colors.purple.shade600,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Speech Pacing Analysis',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Words per minute (WPM) for each sentence during the session',
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black54,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),

            // Summary stats
            _buildSummaryStats(),
            const SizedBox(height: 24),

            // Chart
            SizedBox(
              height: 300,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval: 50,
                    verticalInterval: 1,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey.shade300,
                        strokeWidth: 1,
                      );
                    },
                    getDrawingVerticalLine: (value) {
                      return FlLine(
                        color: Colors.grey.shade300,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: 1,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          final index = value.toInt();
                          if (index >= 0 && index < data.length) {
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: Text(
                                'S${index + 1}',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            );
                          }
                          return Container();
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 50,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          return Text(
                            value.toInt().toString(),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        },
                        reservedSize: 42,
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  minX: 0,
                  maxX: (data.length - 1).toDouble(),
                  minY: 0,
                  maxY: data.map((e) => e.actualWpm).reduce((a, b) => a > b ? a : b) + 50,
                  lineBarsData: [
                    // Expected WPM line
                    LineChartBarData(
                      spots: expectedSpots,
                      isCurved: false,
                      color: Colors.grey.shade500,
                      barWidth: 2,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      dashArray: [5, 5],
                    ),
                    // Actual WPM line
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: Colors.blue,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) {
                          final point = data[index];
                          return FlDotCirclePainter(
                            radius: 6,
                            color: _getCategoryColor(point.pacingCategory),
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(show: false),
                    ),
                  ],
                  lineTouchData: LineTouchData(
                    enabled: true,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                        return touchedBarSpots.map((barSpot) {
                          final flSpot = barSpot;
                          final index = flSpot.x.toInt();
                          if (index >= 0 && index < data.length) {
                            final point = data[index];
                            return LineTooltipItem(
                              'Sentence ${index + 1}\n'
                              'WPM: ${point.actualWpm.toStringAsFixed(1)}\n'
                              'Category: ${_formatCategory(point.pacingCategory)}\n'
                              '"${point.sentenceText.length > 30 ? point.sentenceText.substring(0, 30) + '...' : point.sentenceText}"',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            );
                          }
                          return null;
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Legend
            _buildLegend(),

            const SizedBox(height: 16),

            // Key insights
            _buildInsights(),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStats() {
    final summary = widget.pacingReport.summary;
    final distribution = summary.categoryDistribution;

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Average WPM',
            summary.averageWpm.toStringAsFixed(1),
            Colors.blue,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            'Optimal Pace',
            '${distribution['optimal'] ?? 0}',
            Colors.green,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            'Too Slow',
            '${(distribution['too_slow'] ?? 0) + (distribution['slightly_slow'] ?? 0)}',
            Colors.orange,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            'Too Fast',
            '${distribution['too_fast'] ?? 0}',
            Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: color is MaterialColor ? color.shade700 : color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Legend',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 20,
            runSpacing: 12,
            children: [
              _buildLegendItem('Optimal (125-175 WPM)', Colors.green),
              _buildLegendItem('Slightly Slow (100-124 WPM)', Colors.yellow.shade700),
              _buildLegendItem('Too Slow (<100 WPM)', Colors.orange),
              _buildLegendItem('Too Fast (>175 WPM)', Colors.red),
              _buildLegendItem('Target (150 WPM)', Colors.grey.shade500, isDashed: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color, {bool isDashed = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: isDashed ? null : color.withOpacity(0.7),
              borderRadius: BorderRadius.circular(6),
              border: isDashed ? Border.all(color: color, width: 2) : null,
            ),
            child: isDashed
                ? CustomPaint(
                    painter: DashedCirclePainter(color: color),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsights() {
    final summary = widget.pacingReport.summary;
    final data = summary.pacingOverTime;

    // Calculate trend
    final firstHalf = data.take(data.length ~/ 2).map((e) => e.actualWpm).toList();
    final secondHalf = data.skip(data.length ~/ 2).map((e) => e.actualWpm).toList();
    final firstHalfAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
    final secondHalfAvg = secondHalf.reduce((a, b) => a + b) / secondHalf.length;
    final trend = secondHalfAvg - firstHalfAvg;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.purple.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.purple.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.lightbulb_outline,
                  color: Colors.purple.shade600,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Key Insights',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.purple.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '• Speech showed a ${trend > 0 ? "speeding up" : "slowing down"} trend with ${trend.abs().toStringAsFixed(1)} WPM ${trend > 0 ? "increase" : "decrease"}\n'
            '• First half averaged ${firstHalfAvg.toStringAsFixed(1)} WPM, second half ${secondHalfAvg.toStringAsFixed(1)} WPM\n'
            '• Consistency score was ${summary.consistencyScore.toStringAsFixed(1)} (${summary.consistencyScore > 70 ? "good consistency" : "high variability"})\n'
            '• Session duration: ${(widget.pacingReport.sessionDuration / 60).toStringAsFixed(1)} minutes',
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class DashedLinePainter extends CustomPainter {
  final Color color;

  DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;

    const dashWidth = 3.0;
    const dashSpace = 2.0;
    double startX = 0;

    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, size.height / 2),
        Offset(startX + dashWidth, size.height / 2),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class DashedCirclePainter extends CustomPainter {
  final Color color;

  DashedCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 1;

    // Draw dashed circle border
    const dashLength = 2.0;
    const dashSpace = 1.5;
    final circumference = 2 * 3.14159 * radius;
    final dashCount = (circumference / (dashLength + dashSpace)).floor();

    for (int i = 0; i < dashCount; i++) {
      final angle = (i * 2 * 3.14159) / dashCount;
      final startAngle = angle;
      final endAngle = angle + (dashLength / circumference) * 2 * 3.14159;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        endAngle - startAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
