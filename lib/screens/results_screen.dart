import 'package:flutter/material.dart';
import '../services/http_service.dart';
import '../models/pacing_report.dart';
import '../widgets/pacing_chart.dart';
import '../widgets/highlighted_transcript.dart';

class ResultsScreen extends StatefulWidget {
  final String sessionId;
  final String backendUrl;
  final FullTranscriptAnalysis? transcriptAnalysis;

  const ResultsScreen({
    super.key,
    required this.sessionId,
    required this.backendUrl,
    this.transcriptAnalysis,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> with SingleTickerProviderStateMixin {
  late HttpService _httpService;
  SessionSummary? _summary;
  PacingReport? _pacingReport;
  bool _isLoading = true;
  bool _isPacingLoading = true;
  String? _error;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // Rebuild to update tab button states
    });
    // Convert WebSocket URL to HTTP URL
    final httpUrl = widget.backendUrl
        .replaceFirst('ws://', 'http://')
        .replaceFirst('wss://', 'https://');
    _httpService = HttpService(baseUrl: httpUrl);
    _loadSessionSummary();
    _loadPacingReport();
  }

  Future<void> _loadSessionSummary() async {
    try {
      final summary = await _httpService.getSessionSummary(widget.sessionId);
      
      setState(() {
        _summary = summary;
        _isLoading = false;
        if (summary == null) {
          _error = 'Failed to load session results';
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Error loading results: $e';
      });
    }
  }

  Future<void> _loadPacingReport() async {
    try {
      print('Loading pacing report for session: ${widget.sessionId}');
      print('Backend URL: ${widget.backendUrl}');
      
      final pacingReport = await _httpService.getPacingReport(widget.sessionId);

      print('Pacing report response: $pacingReport');
      
      if (pacingReport != null) {
        print('Pacing report loaded successfully');
        print('Session ID: ${pacingReport.sessionId}');
        print('Total sentences: ${pacingReport.totalSentencesAnalyzed}');
        print('Session duration: ${pacingReport.sessionDuration}');
      } else {
        print('Pacing report is null - check backend endpoint');
      }
      
      setState(() {
        _pacingReport = pacingReport;
        _isPacingLoading = false;
      });
    } catch (e, stackTrace) {
      setState(() {
        _isPacingLoading = false;
      });
      print('Error loading pacing report: $e');
      print('Stack trace: $stackTrace');
    }
  }


  Color _getAccuracyColor(double accuracy) {
    if (accuracy >= 0.8) return Colors.green;
    if (accuracy >= 0.6) return Colors.orange;
    return Colors.red;
  }

  String _getAccuracyLabel(double accuracy) {
    if (accuracy >= 0.9) return 'Excellent';
    if (accuracy >= 0.8) return 'Good';
    if (accuracy >= 0.6) return 'Fair';
    return 'Needs Improvement';
  }

  Widget _buildModernMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black54,
                      ),
                    ),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconTabButton(IconData icon, int index) {
    final isSelected = _tabController.index == index;

    return GestureDetector(
      onTap: () {
        _tabController.animateTo(index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.black : Colors.grey.shade600,
          size: 24,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Results'),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Modern Icon-Only Tab Bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildIconTabButton(
                    Icons.assessment,
                    0,
                  ),
                ),
                Expanded(
                  child: _buildIconTabButton(
                    Icons.abc,
                    1,
                  ),
                ),
                Expanded(
                  child: _buildIconTabButton(
                    Icons.timeline,
                    2,
                  ),
                ),
              ],
            ),
          ),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
          // Summary Tab
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.red.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _error!,
                            style: const TextStyle(fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadSessionSummary,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : _summary == null
                      ? const Center(child: Text('No results available'))
                      : _buildSummaryTab(),

                // Full Transcript Tab
                widget.transcriptAnalysis == null
                    ? const Center(
                        child: Text(
                          'Full transcript analysis not available',
                          style: TextStyle(fontSize: 16),
                        ),
                      )
                    : _buildTranscriptTab(),

                // Pacing Analysis Tab
                _isPacingLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _pacingReport == null
                        ? const Center(
                            child: Text(
                              'Pacing analysis not available',
                              style: TextStyle(fontSize: 16),
                            ),
                          )
                        : SingleChildScrollView(
                            child: PacingChart(pacingReport: _pacingReport!),
                          ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                icon: const Icon(Icons.home),
                label: const Text('Back to Home'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Practice Again'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Modern Header Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade50, Colors.purple.shade50],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue.shade100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.analytics,
                        color: Colors.blue.shade700,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Speech Performance Summary',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            'Session completed • ID: ${widget.sessionId.substring(0, 8)}...',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getOverallColor().withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _getOverallColor().withOpacity(0.3)),
                      ),
                      child: Text(
                        'Grade ${_getOverallGrade()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _getOverallColor(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Performance Metrics Cards
          _buildPerformanceMetrics(),

          const SizedBox(height: 24),

          // Detailed Insights
          _buildDetailedInsights(),

          const SizedBox(height: 24),

          // Quick Actions
          _buildQuickActions(),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Performance Metrics',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),

        // Primary Metrics Row
        Row(
          children: [
            Expanded(
              child: _buildModernMetricCard(
                title: 'Speech Accuracy',
                value: '${(_getTranscriptAccuracy() * 100).toStringAsFixed(1)}%',
                icon: Icons.percent,
                color: _getAccuracyColor(_getTranscriptAccuracy()),
                subtitle: _getAccuracyLabel(_getTranscriptAccuracy()),
                description: 'How closely you matched the reference script',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildModernMetricCard(
                title: 'Pacing Score',
                value: '${(_getPacingScore() * 100).toStringAsFixed(0)}%',
                icon: Icons.timer,
                color: _getPacingScore() >= 0.7 ? Colors.green.shade600 : Colors.orange.shade600,
                subtitle: _getPacingScore() >= 0.7 ? 'Good timing' : 'Practice pacing',
                description: 'Speaking speed and rhythm consistency',
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Secondary Metrics Row
        Row(
          children: [
            Expanded(
              child: _buildModernMetricCard(
                title: 'Content Skipped',
                value: '${_summary!.skipped}',
                icon: Icons.skip_next_outlined,
                color: _summary!.skipped == 0 ? Colors.green.shade600 : Colors.red.shade600,
                subtitle: _summary!.skipped == 0 ? 'Complete coverage' : '${_summary!.skipped} sections missed',
                description: 'Reference content that was omitted',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildModernMetricCard(
                title: 'Session Duration',
                value: _getSessionDuration(),
                icon: Icons.access_time,
                color: Colors.blue.shade600,
                subtitle: 'Total speaking time',
                description: 'Time spent on this practice session',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailedInsights() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.lightbulb_outline,
                  color: Colors.orange.shade700,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Key Insights',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.orange.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          ..._getInsightsList().map((insight) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: insight['color'],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    insight['text'],
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What\'s Next?',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Based on your performance, here are some suggestions:',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _getActionChips(),
          ),
        ],
      ),
    );
  }

  double _getTranscriptAccuracy() {
    // Get accuracy from upload-file transcript analysis
    if (widget.transcriptAnalysis != null) {
      return widget.transcriptAnalysis!.overallAccuracy;
    }
    // Fallback to session summary if available
    return _summary?.accuracy ?? 0.0;
  }

  double _getPacingScore() {
    // Calculate pacing score from pacing report data
    if (_pacingReport != null && _pacingReport!.summary.categoryDistribution.isNotEmpty) {
      final distribution = _pacingReport!.summary.categoryDistribution;

      // Get total sentences
      final totalSentences = distribution.values.fold(0, (sum, count) => sum + count);
      if (totalSentences == 0) return 0.0;

      // Calculate weighted score based on pacing categories
      final optimal = distribution['optimal'] ?? 0;
      final slightlySlow = distribution['slightly_slow'] ?? 0;
      final slightlyFast = distribution['slightly_fast'] ?? 0;
      final tooSlow = distribution['too_slow'] ?? 0;
      final tooFast = distribution['too_fast'] ?? 0;

      // Weight: optimal=1.0, slightly_slow/fast=0.7, too_slow/fast=0.3
      final weightedScore = (optimal * 1.0 +
                           (slightlySlow + slightlyFast) * 0.7 +
                           (tooSlow + tooFast) * 0.3) / totalSentences;

      return weightedScore.clamp(0.0, 1.0);
    }
    // Fallback to session summary if available
    return _summary?.pacing ?? 0.0;
  }

  String _getOverallGrade() {
    final avgScore = (_getTranscriptAccuracy() + _getPacingScore()) / 2;
    if (avgScore >= 0.9) return 'A';
    if (avgScore >= 0.8) return 'B';
    if (avgScore >= 0.7) return 'C';
    if (avgScore >= 0.6) return 'D';
    return 'F';
  }

  Color _getOverallColor() {
    final avgScore = (_getTranscriptAccuracy() + _getPacingScore()) / 2;
    if (avgScore >= 0.8) return Colors.green;
    if (avgScore >= 0.6) return Colors.orange;
    return Colors.red;
  }

  String _formatMistakeType(String type) {
    switch (type.toUpperCase()) {
      case 'PARAPHRASE':
        return 'Paraphrased Content';
      case 'SENTENCE_SKIP':
        return 'Skipped Sentence';
      case 'POSITION_SWAP':
        return 'Order Mismatch';
      case 'WORD_SUBSTITUTION':
        return 'Word Substitution';
      case 'OFF-TRACK CONTENT':
        return 'Off-Track Content';
      case 'MISSING WORDS':
        return 'Missing Words';
      case 'EXTRA WORDS':
        return 'Extra Words';
      default:
        return type;
    }
  }

  String _getMistakeSubtitle(String type) {
    switch (type.toUpperCase()) {
      case 'PARAPHRASE':
        return 'Similar meaning, different wording';
      case 'SENTENCE_SKIP':
        return 'Reference sentence omitted';
      case 'POSITION_SWAP':
        return 'Correct content, wrong sequence';
      case 'WORD_SUBSTITUTION':
        return 'Individual word replaced';
      case 'OFF-TRACK CONTENT':
        return 'Unrelated to reference script';
      case 'MISSING WORDS':
        return 'Words omitted from reference';
      case 'EXTRA WORDS':
        return 'Additional words not in reference';
      default:
        return '';
    }
  }

  String _getOriginalLabel(String type) {
    switch (type.toUpperCase()) {
      case 'PARAPHRASE':
        return 'Your paraphrase:';
      case 'POSITION_SWAP':
        return 'Your version (wrong position):';
      case 'WORD_SUBSTITUTION':
        return 'What you said:';
      case 'EXTRA WORDS':
        return 'Extra words added:';
      default:
        return 'What you said:';
    }
  }

  String _getExpectedLabel(String type) {
    switch (type.toUpperCase()) {
      case 'PARAPHRASE':
        return 'Original reference:';
      case 'SENTENCE_SKIP':
        return 'Missing sentence:';
      case 'POSITION_SWAP':
        return 'Correct position:';
      case 'WORD_SUBSTITUTION':
        return 'Correct wording:';
      case 'MISSING WORDS':
        return 'Missing words:';
      default:
        return 'Suggested improvement:';
    }
  }

  String _getSessionDuration() {
    // Mock duration calculation - in a real app this would come from the session data
    return '2m 34s';
  }

  List<Map<String, dynamic>> _getInsightsList() {
    final insights = <Map<String, dynamic>>[];
    final accuracy = _getTranscriptAccuracy();
    final pacing = _getPacingScore();

    if (accuracy >= 0.8) {
      insights.add({
        'text': 'Excellent accuracy! You closely followed the reference script with minimal deviations.',
        'color': Colors.green.shade600,
      });
    } else if (accuracy >= 0.6) {
      insights.add({
        'text': 'Good accuracy with room for improvement. Focus on matching the exact wording more closely.',
        'color': Colors.orange.shade600,
      });
    } else {
      insights.add({
        'text': 'Significant deviations from the script detected. Practice reading the reference more carefully.',
        'color': Colors.red.shade600,
      });
    }

    if (pacing >= 0.7) {
      insights.add({
        'text': 'Your pacing was consistent and natural. Great job maintaining good speaking rhythm.',
        'color': Colors.green.shade600,
      });
    } else {
      insights.add({
        'text': 'Work on maintaining consistent pacing. Try practicing with a metronome or timer.',
        'color': Colors.orange.shade600,
      });
    }

    // Add pacing-specific insights based on distribution
    if (_pacingReport != null) {
      final distribution = _pacingReport!.summary.categoryDistribution;
      final tooFast = distribution['too_fast'] ?? 0;
      final tooSlow = distribution['too_slow'] ?? 0;

      if (tooFast > tooSlow && tooFast > 0) {
        insights.add({
          'text': 'You tend to speak too quickly. Try slowing down and pausing between sentences.',
          'color': Colors.orange.shade600,
        });
      } else if (tooSlow > 0) {
        insights.add({
          'text': 'You tend to speak too slowly. Work on increasing your speaking pace slightly.',
          'color': Colors.orange.shade600,
        });
      }
    }

    final skipped = _summary?.skipped ?? 0;
    if (skipped == 0) {
      insights.add({
        'text': 'Perfect coverage! You didn\'t skip any parts of the reference content.',
        'color': Colors.green.shade600,
      });
    } else {
      insights.add({
        'text': 'You skipped $skipped section${skipped > 1 ? 's' : ''}. Make sure to cover all reference content.',
        'color': Colors.red.shade600,
      });
    }

    return insights;
  }

  List<Widget> _getActionChips() {
    final chips = <Widget>[];
    final accuracy = _getTranscriptAccuracy();
    final pacing = _getPacingScore();

    if (accuracy < 0.7) {
      chips.add(_buildActionChip(
        'Practice Script Reading',
        Icons.menu_book_outlined,
        Colors.blue.shade600,
        () {},
      ));
    }

    if (pacing < 0.7) {
      chips.add(_buildActionChip(
        'Improve Pacing',
        Icons.timer_outlined,
        Colors.orange.shade600,
        () {},
      ));
    }

    final skipped = _summary?.skipped ?? 0;
    if (skipped > 0) {
      chips.add(_buildActionChip(
        'Content Coverage Tips',
        Icons.checklist_outlined,
        Colors.red.shade600,
        () {},
      ));
    }

    chips.add(_buildActionChip(
      'Try Again',
      Icons.refresh_outlined,
      Colors.green.shade600,
      () {
        Navigator.pop(context);
      },
    ));

    chips.add(_buildActionChip(
      'View Detailed Analysis',
      Icons.analytics_outlined,
      Colors.purple.shade600,
      () {
        _tabController.animateTo(1); // Switch to transcript tab
      },
    ));

    return chips;
  }

  Widget _buildActionChip(String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTranscriptTab() {
    final analysis = widget.transcriptAnalysis!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'Full Transcript Analysis',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'What you actually said vs. what was expected',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 24),

          // Overall accuracy
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.percent,
                    color: _getAccuracyColor(analysis.overallAccuracy),
                    size: 32,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Overall Accuracy',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${(analysis.overallAccuracy * 100).toStringAsFixed(1)}%',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: _getAccuracyColor(analysis.overallAccuracy),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getAccuracyColor(analysis.overallAccuracy).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getAccuracyColor(analysis.overallAccuracy),
                      ),
                    ),
                    child: Text(
                      _getAccuracyLabel(analysis.overallAccuracy),
                      style: TextStyle(
                        color: _getAccuracyColor(analysis.overallAccuracy),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // AI Analysis Summary
          if (analysis.summary.isNotEmpty) ...[
            Container(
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
                  color: Colors.blue.shade200,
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
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.psychology,
                            color: Colors.blue.shade100,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'AI Analysis Summary',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade100),
                      ),
                      child: Text(
                        analysis.summary,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Full transcript
          Container(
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
                color: Colors.green.shade200,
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
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.record_voice_over,
                          color: Colors.green.shade100,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'What You Said',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade100),
                    ),
                    child: HighlightedTranscript(
                      fullTranscript: analysis.fullTranscript,
                      mistakes: analysis.mistakes,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Highlight Legend
          HighlightLegend(mistakes: analysis.mistakes),
          const SizedBox(height: 24),

          // Mistakes section
          if (analysis.mistakes.isNotEmpty) ...[
            Text(
              'Areas for Improvement',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...analysis.mistakes.map((mistake) => _buildMistakeCard(mistake)),
          ] else ...[
            Container(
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
                  color: Colors.green.shade200,
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.celebration,
                        size: 48,
                        color: Colors.green.shade600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Excellent Work!',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No significant mistakes were detected in your speech. You delivered a clear and accurate presentation.',
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMistakeCard(TranscriptMistake mistake) {
    Color severityColor;
    IconData severityIcon;
    Color backgroundColor;
    IconData typeIcon;

    // Determine colors based on severity
    switch (mistake.severity.toLowerCase()) {
      case 'high':
        severityColor = Colors.red.shade600;
        backgroundColor = Colors.red.shade50;
        severityIcon = Icons.error_outline;
        break;
      case 'medium':
        severityColor = Colors.orange.shade600;
        backgroundColor = Colors.orange.shade50;
        severityIcon = Icons.warning_amber_outlined;
        break;
      case 'low':
      default:
        severityColor = Colors.blue.shade600;
        backgroundColor = Colors.blue.shade50;
        severityIcon = Icons.info_outline;
        break;
    }

    // Determine type-specific icon
    switch (mistake.type.toUpperCase()) {
      case 'PARAPHRASE':
        typeIcon = Icons.swap_horizontal_circle_outlined;
        break;
      case 'SENTENCE_SKIP':
        typeIcon = Icons.skip_next_outlined;
        break;
      case 'POSITION_SWAP':
        typeIcon = Icons.shuffle_outlined;
        break;
      case 'WORD_SUBSTITUTION':
        typeIcon = Icons.find_replace_outlined;
        break;
      case 'OFF-TRACK CONTENT':
        typeIcon = Icons.trending_down_outlined;
        break;
      case 'MISSING WORDS':
        typeIcon = Icons.remove_circle_outline;
        break;
      case 'EXTRA WORDS':
        typeIcon = Icons.add_circle_outline;
        break;
      default:
        typeIcon = Icons.help_outline;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
          color: severityColor.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with type and severity indicators
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    typeIcon,
                    color: severityColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatMistakeType(mistake.type),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      if (_getMistakeSubtitle(mistake.type).isNotEmpty)
                        Text(
                          _getMistakeSubtitle(mistake.type),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: severityColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    mistake.severity.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      color: severityColor,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Description
            Text(
              mistake.description,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: Colors.black87,
              ),
            ),

            // Original vs Expected section with enhanced labeling
            if (mistake.original.isNotEmpty || mistake.expected.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (mistake.original.isNotEmpty) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              color: Colors.red.shade600,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getOriginalLabel(mistake.type),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red.shade700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    mistake.original,
                                    style: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],

                    if (mistake.original.isNotEmpty && mistake.expected.isNotEmpty)
                      const SizedBox(height: 16),

                    if (mistake.expected.isNotEmpty) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.green.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              color: Colors.green.shade600,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getExpectedLabel(mistake.type),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.green.shade700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    mistake.expected,
                                    style: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
