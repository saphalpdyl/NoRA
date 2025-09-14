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

    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Speech Pacing Analysis',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Words per minute (WPM) for each sentence during the session',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color is MaterialColor ? color.shade700 : color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color is MaterialColor ? color.shade600 : color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _buildLegendItem('Optimal (125-175 WPM)', Colors.green),
        _buildLegendItem('Slightly Slow (100-124 WPM)', Colors.yellow.shade700),
        _buildLegendItem('Too Slow (<100 WPM)', Colors.orange),
        _buildLegendItem('Too Fast (>175 WPM)', Colors.red),
        _buildLegendItem('Target (150 WPM)', Colors.grey.shade500, isDashed: true),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, {bool isDashed = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 3,
          decoration: BoxDecoration(
            color: isDashed ? null : color,
            border: isDashed ? Border.all(color: color) : null,
          ),
          child: isDashed
              ? CustomPaint(
                  painter: DashedLinePainter(color: color),
                )
              : null,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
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
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Key Insights:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '• Speech showed a ${trend > 0 ? "speeding up" : "slowing down"} trend with ${trend.abs().toStringAsFixed(1)} WPM ${trend > 0 ? "increase" : "decrease"}\n'
            '• First half averaged ${firstHalfAvg.toStringAsFixed(1)} WPM, second half ${secondHalfAvg.toStringAsFixed(1)} WPM\n'
            '• Consistency score was ${summary.consistencyScore.toStringAsFixed(1)} (${summary.consistencyScore > 70 ? "good consistency" : "high variability"})\n'
            '• Session duration: ${(widget.pacingReport.sessionDuration / 60).toStringAsFixed(1)} minutes',
            style: TextStyle(
              fontSize: 12,
              color: Colors.blue.shade700,
              height: 1.4,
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
