import 'package:flutter/material.dart';
import 'package:sarzmate/app/theme/app_colors.dart';

/// Pale green tint used behind icons and chips. It changes with the theme.
Color iconTint(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
        ? AppColors.lightIconTint
        : AppColors.darkBorder;

/// Letters for a round badge: "Diya" -> "DI", "sara_knight" -> "SK".
String badgeFor(String name) {
  final words =
  name.split(RegExp(r'[ _]')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  if (words.length > 1) return (words[0][0] + words[1][0]).toUpperCase();
  final w = words.first;
  return (w.length < 2 ? w : w.substring(0, 2)).toUpperCase();
}

/// A rounded card with a thin border. Give it [onTap] to make it tappable.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: color ?? scheme.surface,
      clipBehavior: Clip.antiAlias, // keeps the tap ripple inside the corners
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
            color: borderColor ?? scheme.outline, width: borderWidth),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A rounded square with an icon inside. [filled] makes it solid green.
class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key, this.size = 38, this.filled = false});

  final IconData icon;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? scheme.primary : iconTint(context),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon,
          size: size * 0.5,
          color: filled ? scheme.onPrimary : scheme.primary),
    );
  }
}

/// A small rounded label such as "312 online" or "+18".
class PillChip extends StatelessWidget {
  const PillChip(this.label, {super.key, this.dot = false});

  final String label;
  final bool dot; // show the little green "online" dot

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: iconTint(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                  color: AppColors.success, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(label,
              style: text.labelMedium?.copyWith(color: scheme.primary)),
        ],
      ),
    );
  }
}

/// A row of choices where one is selected (time control, Host/Join, filters).
class SegmentedChoice extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isLight = scheme.brightness == Brightness.light;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isLight ? const Color(0xFFF2F1EB) : AppColors.darkBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected
                        ? (isLight ? scheme.surface : scheme.primary)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: i == selected && isLight
                        ? Border.all(color: scheme.outline)
                        : null,
                  ),
                  child: Text(
                    options[i],
                    style: (i == selected ? text.labelLarge : text.labelMedium)
                        ?.copyWith(
                      color: i == selected
                          ? (isLight ? scheme.primary : scheme.onPrimary)
                          : text.bodySmall?.color,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A big number with a small label under it ("42" / "Games").
class StatBlock extends StatelessWidget {
  const StatBlock(this.value, this.label, {super.key});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: text.headlineSmall),
        const SizedBox(height: 2),
        Text(label, style: text.bodySmall),
      ],
    );
  }
}

/// A badge with the player's initials. [round] makes it a circle.
class InitialsBadge extends StatelessWidget {
  const InitialsBadge(
      this.name, {
        super.key,
        this.size = 36,
        this.round = false,
        this.background,
        this.foreground,
      });

  final String name;
  final double size;
  final bool round;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background ?? iconTint(context),
        shape: round ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: round ? null : BorderRadius.circular(size * 0.3),
      ),
      child: Text(badgeFor(name),
          style: text.labelMedium?.copyWith(color: foreground ?? scheme.primary)),
    );
  }
}

/// The full-width green button, with an optional spinner and arrow icon.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = scheme.onPrimary.withValues(alpha: onPressed == null ? 0.6 : 1);

    return FilledButton(
      // While loading we keep the button "enabled" so it keeps its color.
      onPressed: loading ? () {} : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: loading
          ? SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
            strokeWidth: 2, color: scheme.onPrimary),
      )
          : Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: text.labelLarge?.copyWith(color: fg)),
          if (icon != null) ...[
            const SizedBox(width: 8),
            Icon(icon, size: 16, color: fg),
          ],
        ],
      ),
    );
  }
}