import 'package:flutter/material.dart';
import 'speech_session_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String backendUrl = 'ws://localhost:8000';
  final TextEditingController _transcriptController = TextEditingController();

  void _startSpeechSession() {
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

  @override
  void dispose() {
    _transcriptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Welcome Section
              Text(
                'Configuration',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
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
            ],
          ),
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
