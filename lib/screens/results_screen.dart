import 'package:flutter/material.dart';
import '../services/http_service.dart';
import '../models/pacing_report.dart';
import '../widgets/pacing_chart.dart';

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

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Flexible(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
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
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Summary', icon: Icon(Icons.assessment)),
            Tab(text: 'Full Transcript', icon: Icon(Icons.abc)),
            Tab(text: 'Pacing Analysis', icon: Icon(Icons.timeline)),
          ],
        ),
      ),
      body: TabBarView(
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
          // Header
          Text(
            'Your Speech Performance',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Session ID: ${widget.sessionId}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 24),

          // Metrics Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.2,
            children: [
              _buildMetricCard(
                title: 'Accuracy',
                value: '${(_summary!.accuracy * 100).toStringAsFixed(1)}%',
                icon: Icons.track_changes,
                color: _getAccuracyColor(_summary!.accuracy),
                subtitle: _getAccuracyLabel(_summary!.accuracy),
              ),
              _buildMetricCard(
                title: 'Words Skipped',
                value: '${_summary!.skipped}',
                icon: Icons.skip_next,
                color: _summary!.skipped == 0 ? Colors.green : Colors.orange,
                subtitle: _summary!.skipped == 0 ? 'Perfect!' : 'Room for improvement',
              ),
              _buildMetricCard(
                title: 'Pacing Score',
                value: '${(_summary!.pacing * 100).toStringAsFixed(0)}%',
                icon: Icons.speed,
                color: _summary!.pacing >= 0.7 ? Colors.green : Colors.orange,
                subtitle: _summary!.pacing >= 0.7 ? 'Good pace' : 'Work on timing',
              ),
              _buildMetricCard(
                title: 'Overall',
                value: _getOverallGrade(),
                icon: Icons.grade,
                color: _getOverallColor(),
                subtitle: 'Combined score',
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Feedback Section
          Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.feedback,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Personalized Feedback',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _summary!.feedback,
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getOverallGrade() {
    if (_summary == null) return 'N/A';
    
    final avgScore = (_summary!.accuracy + _summary!.pacing) / 2;
    if (avgScore >= 0.9) return 'A';
    if (avgScore >= 0.8) return 'B';
    if (avgScore >= 0.7) return 'C';
    if (avgScore >= 0.6) return 'D';
    return 'F';
  }

  Color _getOverallColor() {
    if (_summary == null) return Colors.grey;

    final avgScore = (_summary!.accuracy + _summary!.pacing) / 2;
    if (avgScore >= 0.8) return Colors.green;
    if (avgScore >= 0.6) return Colors.orange;
    return Colors.red;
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

          // Summary
          if (analysis.summary.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.summarize,
                          color: Theme.of(context).primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'AI Analysis Summary',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      analysis.summary,
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Full transcript
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.record_voice_over,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'What You Said',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      analysis.fullTranscript.isNotEmpty
                          ? analysis.fullTranscript
                          : 'No transcript available',
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.celebration,
                      size: 48,
                      color: Colors.green.shade400,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Excellent Work!',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No significant mistakes were detected in your speech.',
                      style: const TextStyle(fontSize: 16),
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

    switch (mistake.severity.toLowerCase()) {
      case 'high':
        severityColor = Colors.red;
        severityIcon = Icons.error;
        break;
      case 'medium':
        severityColor = Colors.orange;
        severityIcon = Icons.warning;
        break;
      case 'low':
      default:
        severityColor = Colors.blue;
        severityIcon = Icons.info;
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(severityIcon, color: severityColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    mistake.type,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: severityColor,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: severityColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: severityColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    mistake.severity,
                    style: TextStyle(
                      fontSize: 12,
                      color: severityColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Text(
              mistake.description,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),

            if (mistake.original.isNotEmpty || mistake.expected.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (mistake.original.isNotEmpty) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.close, color: Colors.red.shade400, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'What you said:',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.red.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(left: 24),
                        child: Text(
                          mistake.original,
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],

                    if (mistake.original.isNotEmpty && mistake.expected.isNotEmpty)
                      const SizedBox(height: 12),

                    if (mistake.expected.isNotEmpty) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check, color: Colors.green.shade400, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'Suggested:',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(left: 24),
                        child: Text(
                          mistake.expected,
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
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
