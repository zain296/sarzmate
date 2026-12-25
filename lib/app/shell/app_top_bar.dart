import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/app/widgets/sarz_logo.dart';
import 'package:sarzmate/data/models/app_user.dart';

class AppTopBar extends StatelessWidget {
  const AppTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: scheme.outline)),
      ),
      child: Row(
        children: [
          const SarzLogo(size: 32),
          const SizedBox(width: 12),
          Text.rich(
            TextSpan(
              text: 'Sarz',
              children: [
                TextSpan(
                  text: 'Mate',
                  style: TextStyle(color: scheme.primary),
                ),
              ],
            ),
            style: text.titleLarge,
          ),
          const Spacer(),
          // The initials come from the signed-in user (or "Guest").
          ValueListenableBuilder<AppUser?>(
            valueListenable: CurrentUser.user,
            builder: (context, user, _) => _Avatar(
              initials: badgeFor(user?.displayName ?? 'Guest'),
              color: scheme.primary,
              textColor: scheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String initials;
  final Color color;
  final Color textColor;

  const _Avatar({
    required this.initials,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        initials,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: textColor),
      ),
    );
  }
}