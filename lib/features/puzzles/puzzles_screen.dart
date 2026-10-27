import 'package:flutter/material.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/features/puzzles/puzzle_play_screen.dart';

class PuzzlesScreen extends StatelessWidget {
  const PuzzlesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconBox(Icons.extension_outlined, size: 76),
              const SizedBox(height: 20),
              Text('DAILY TRAINING', style: text.labelSmall),
              const SizedBox(height: 8),
              Text('Sharpen your tactics',
                  textAlign: TextAlign.center, style: text.headlineMedium),
              const SizedBox(height: 10),
              Text(
                'Solve curated positions, build your streak, and watch your puzzle rating climb.',
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 220,
                child: PrimaryButton(
                  label: 'Explore puzzles',
                  icon: Icons.arrow_forward,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PuzzlePlayScreen()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}