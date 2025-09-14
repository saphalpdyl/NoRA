import 'package:flutter/material.dart';
import '../services/http_service.dart';

class HighlightedTranscript extends StatelessWidget {
  final String fullTranscript;
  final List<TranscriptMistake> mistakes;

  const HighlightedTranscript({
    super.key,
    required this.fullTranscript,
    required this.mistakes,
  });

  @override
  Widget build(BuildContext context) {
    if (fullTranscript.isEmpty) {
      return const Text(
        'No transcript available',
        style: TextStyle(
          fontSize: 16,
          height: 1.6,
          fontStyle: FontStyle.italic,
          color: Colors.grey,
        ),
      );
    }

    // If no mistakes with highlighting, show plain text
    final highlightedMistakes = mistakes.where((m) => m.highlightColor != null && m.original.isNotEmpty).toList();
    if (highlightedMistakes.isEmpty) {
      return Text(
        fullTranscript,
        style: const TextStyle(
          fontSize: 16,
          height: 1.6,
        ),
      );
    }

    return _buildHighlightedText();
  }

  Widget _buildHighlightedText() {
    final List<TextSpan> spans = [];
    String remainingText = fullTranscript;
    int currentIndex = 0;

    // Sort mistakes by their position in the text for proper highlighting
    final sortedMistakes = mistakes
        .where((m) => m.highlightColor != null && m.original.isNotEmpty)
        .toList();

    // Sort by where they appear in the transcript
    sortedMistakes.sort((a, b) {
      final aIndex = fullTranscript.toLowerCase().indexOf(a.original.toLowerCase(), currentIndex);
      final bIndex = fullTranscript.toLowerCase().indexOf(b.original.toLowerCase(), currentIndex);
      return aIndex.compareTo(bIndex);
    });

    for (final mistake in sortedMistakes) {
      final mistakeText = mistake.original;
      final highlightColor = _getColorFromString(mistake.highlightColor!);

      // Find the mistake text in the remaining transcript
      final mistakeIndex = remainingText.toLowerCase().indexOf(mistakeText.toLowerCase());

      if (mistakeIndex >= 0) {
        // Add text before the mistake (if any)
        if (mistakeIndex > 0) {
          spans.add(TextSpan(
            text: remainingText.substring(0, mistakeIndex),
            style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
          ));
        }

        // Add the highlighted mistake text
        spans.add(TextSpan(
          text: remainingText.substring(mistakeIndex, mistakeIndex + mistakeText.length),
          style: TextStyle(
            fontSize: 16,
            height: 1.6,
            backgroundColor: highlightColor.withOpacity(0.3),
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ));

        // Update remaining text and current index
        remainingText = remainingText.substring(mistakeIndex + mistakeText.length);
        currentIndex += mistakeIndex + mistakeText.length;
      }
    }

    // Add any remaining text
    if (remainingText.isNotEmpty) {
      spans.add(TextSpan(
        text: remainingText,
        style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
      ));
    }

    return RichText(
      text: TextSpan(children: spans),
    );
  }

  Color _getColorFromString(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'red':
        return Colors.red;
      case 'yellow':
        return Colors.yellow;
      case 'orange':
        return Colors.orange;
      case 'lightblue':
        return Colors.lightBlue;
      case 'green':
        return Colors.green;
      case 'purple':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}

class HighlightLegend extends StatelessWidget {
  final List<TranscriptMistake> mistakes;

  const HighlightLegend({
    super.key,
    required this.mistakes,
  });

  @override
  Widget build(BuildContext context) {
    // Get unique highlight colors from mistakes
    final colorTypes = <String, String>{};
    for (final mistake in mistakes) {
      if (mistake.highlightColor != null) {
        colorTypes[mistake.highlightColor!] = mistake.type;
      }
    }

    if (colorTypes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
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
          color: Colors.grey.shade300,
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
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.palette_outlined,
                    color: Colors.grey.shade700,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Highlight Legend',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: colorTypes.entries.map((entry) {
                final color = _getColorFromString(entry.key);
                final description = _getHighlightDescription(entry.key);

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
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
                          color: color.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Color _getColorFromString(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'red':
        return Colors.red;
      case 'yellow':
        return Colors.yellow;
      case 'orange':
        return Colors.orange;
      case 'lightblue':
        return Colors.lightBlue;
      case 'green':
        return Colors.green;
      case 'purple':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getHighlightDescription(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'red':
        return 'Off-track content';
      case 'yellow':
        return 'Minor mistakes/deviations';
      case 'orange':
        return 'Missing content';
      case 'lightblue':
        return 'Extra content';
      case 'green':
        return 'Good match';
      case 'purple':
        return 'Other issues';
      default:
        return 'Unknown';
    }
  }
}