import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

class QuickPlayCard extends StatelessWidget {
  const QuickPlayCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('QUICK PLAY', style: text.labelSmall),
              const Spacer(),
              const _OnlineChip(count: 312), // fake count for Part 1
            ],
          ),
          const SizedBox(height: 8),
          Text('Start a new game', style: text.titleLarge),
          // Mode rows and time control arrive in chunk 5b.
        ],
      ),
    );
  }
}

class _OnlineChip extends StatelessWidget {
  final int count;
  const _OnlineChip({required this.count});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isLight = scheme.brightness == Brightness.light;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isLight ? AppColors.lightIconTint : AppColors.darkBorder,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text('$count online',
              style: text.labelMedium?.copyWith(color: scheme.primary)),
        ],
      ),
    );
  }
}