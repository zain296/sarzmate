import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/match_record.dart';

// Small helpers shared by the History screens.
Color resultColor(BuildContext context, MatchResult r) {
  switch (r) {
    case MatchResult.won:
      return Theme.of(context).colorScheme.primary;
    case MatchResult.lost:
      return AppColors.lossRed;
    case MatchResult.draw:
      return AppColors.amber;
  }
}

String resultLabel(MatchResult r) => switch (r) {
  MatchResult.won => 'Won',
  MatchResult.lost => 'Lost',
  MatchResult.draw => 'Draw',
};

String deltaLabel(int d) => d > 0 ? '+$d' : '$d';

/// One row in a list of games.
class MatchRow extends StatelessWidget {
  const MatchRow({super.key, required this.match, required this.onTap});
  final MatchRecord match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = resultColor(context, match.result);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            InitialsBadge(match.opponent, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(match.opponent, style: text.titleMedium),
                  Text('${match.mode} · ${match.timeLabel}',
                      style: text.bodySmall),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(resultLabel(match.result),
                    style: text.labelLarge?.copyWith(color: color)),
                Text(deltaLabel(match.ratingChange),
                    style: text.labelMedium?.copyWith(color: color)),
              ],
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, size: 18, color: text.bodySmall?.color),
          ],
        ),
      ),
    );
  }
}