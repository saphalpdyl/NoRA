import 'package:flutter/material.dart';
import 'speech_session_screen.dart';
import 'results_screen.dart';
import '../services/http_service.dart';
import '../widgets/dotted_grid_background.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String backendUrl = 'ws://localhost:8000';
  bool _isLoading = false;

  void _startSession() async {
    setState(() {
      _isLoading = true;
    });

    // Fake loading delay to simulate loading saved transcript
    await Future.delayed(const Duration(seconds: 1));

    // Mock saved transcript - in a real app, this would load from storage
    const savedTranscript = """Good morning, everyone, and thank you for being here today.
I want to talk about the critical role of green spaces in our cities.
But we are now at a turning point.
Recent studies show that accessible green areas significantly improve public health.
They reduce stress, and lower rates of illness.
Think of these spaces not just as amenities but as essential infrastructure for a thriving city.
We must invest in creating more parks, community gardens, and rooftop green spaces.
This requires innovative thinking and collaboration between city officials and local communities.
By working together, we can transform our urban landscapes into healthier, more sustainable places for generations to come.
Thank you.""";

    setState(() {
      _isLoading = false;
    });

    // Navigate to speech session with loaded transcript
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SpeechSessionScreen(
          backendUrl: backendUrl,
          referenceTranscript: savedTranscript,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DottedGridBackground(
        dotSize: 2.0,
        spacing: 25.0,
        dotColor: Colors.deepPurple.shade200.withOpacity(0.3),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.deepPurple.shade50.withOpacity(0.8),
                Colors.white.withOpacity(0.8),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // App Logo/Icon
                    Image.asset(
                      'assets/nora_logo.png',
                      width: 200,
                      height: 200,
                    ),

                    const SizedBox(height: 40),

                    // Subtitle
                    Text(
                      'Your Invisible-indetectable speech coach',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 60),

                    // Start Session Button
                    if (_isLoading)
                      Column(
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            'Loading saved transcript...',
                            style: TextStyle(
                              color: Colors.deepPurple.shade600,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _startSession,
                          icon: const Icon(Icons.play_arrow, size: 28),
                          label: const Text(
                            'Start Session',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple.shade600,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                        ),
                      ),

                    const SizedBox(height: 40),

                    // Info text
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.deepPurple.shade200,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.deepPurple.shade600,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Practice your speech with AI-powered analysis and real-time feedback',
                              style: TextStyle(
                                color: Colors.deepPurple.shade700,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
