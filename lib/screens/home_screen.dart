import 'package:flutter/material.dart';
import 'speech_session_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _backendUrlController = TextEditingController();
  final TextEditingController _transcriptController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Default backend URL for development
    _backendUrlController.text = 'ws://localhost:8000';
  }

  void _startSpeechSession() {
    final backendUrl = _backendUrlController.text.trim();
    if (backendUrl.isEmpty) {
      _showErrorDialog('Invalid URL', 'Please enter a valid backend URL.');
      return;
    }

    final referenceTranscript = _transcriptController.text.trim();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SpeechSessionScreen(
          backendUrl: backendUrl,
          referenceTranscript: referenceTranscript.isEmpty ? null : referenceTranscript,
        ),
      ),
    );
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

  @override
  void dispose() {
    _backendUrlController.dispose();
    _transcriptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nora - Speech Practice'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Welcome Section
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).primaryColor.withOpacity(0.1),
                    Theme.of(context).primaryColor.withOpacity(0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.mic,
                    size: 64,
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome to Nora',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Practice your speeches with real-time haptic feedback',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Configuration Section
            Text(
              'Configuration',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Backend URL Input
            TextField(
              controller: _backendUrlController,
              decoration: const InputDecoration(
                labelText: 'Backend URL',
                hintText: 'ws://localhost:8000',
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
                helperText: 'WebSocket URL of your FastAPI backend',
              ),
              keyboardType: TextInputType.url,
            ),

            const SizedBox(height: 16),

            // Reference Transcript Input
            TextField(
              controller: _transcriptController,
              decoration: const InputDecoration(
                labelText: 'Reference Transcript (Optional)',
                hintText: 'Enter your speech text here...',
                prefixIcon: Icon(Icons.text_fields),
                border: OutlineInputBorder(),
                helperText: 'Leave empty to use backend default',
              ),
              maxLines: 4,
              textInputAction: TextInputAction.newline,
            ),

            const SizedBox(height: 32),

            // Features Section
            Text(
              'Features',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            _buildFeatureCard(
              icon: Icons.vibration,
              title: 'Haptic Feedback',
              description: 'Feel vibrations when you go off-script or reach milestones',
            ),
            const SizedBox(height: 12),

            _buildFeatureCard(
              icon: Icons.analytics,
              title: 'Real-time Analysis',
              description: 'Get instant feedback on your speech progress',
            ),
            const SizedBox(height: 12),

            _buildFeatureCard(
              icon: Icons.assessment,
              title: 'Detailed Results',
              description: 'View accuracy, pacing, and improvement suggestions',
            ),

            const SizedBox(height: 32),

            // Start Button
            ElevatedButton.icon(
              onPressed: _startSpeechSession,
              icon: const Icon(Icons.play_arrow, size: 28),
              label: const Text(
                'Start Speech Practice',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Instructions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Text(
                        'How it works',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '1. Make sure your FastAPI backend is running\n'
                    '2. Enter the backend URL (default: ws://localhost:8000)\n'
                    '3. Optionally add your speech transcript\n'
                    '4. Tap "Start Speech Practice" to begin\n'
                    '5. Feel haptic feedback as you speak',
                    style: TextStyle(height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: Theme.of(context).primaryColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
