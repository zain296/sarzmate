import 'package:flutter/material.dart';
import '../../app/responsive/content_width.dart';
import 'date_label.dart';
import 'package:sarzmate/app/widgets/quick_play_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: ContentWidth(
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(dateLabel(DateTime.now()), style: text.labelSmall),
            const SizedBox(height: 8),
            // Placeholder name: it comes from the signed-in user later.
            Text('Ready for your next move, Diya?',
                style: text.headlineMedium),
            const SizedBox(height: 6),
            Text('Choose a mode and start playing.', style: text.bodySmall),
            const SizedBox(height: 20),
            const QuickPlayCard(),
          ],
        ),
      ),
    );
  }
}