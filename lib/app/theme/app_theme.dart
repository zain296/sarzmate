import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';
import 'app_text.dart';

class AppTheme {
  AppTheme._();

  static const fontFamily = 'PlusJakartaSans';

  static ThemeData get light => _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.lightPrimary,
      onPrimary: Colors.white,
      secondary: AppColors.lightSelected,
      onSecondary: Colors.white,
      error: AppColors.lossRed,
      onError: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightText,
      outline: AppColors.lightBorder,
      // No colored "tint" on app bars, dialogs and menus.
      surfaceTint: Colors.transparent,
    ),
    AppColors.lightBackground,
  );

  static ThemeData get dark => _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.darkBackground,
      secondary: AppColors.darkPrimary,
      onSecondary: AppColors.darkBackground,
      error: AppColors.lossRed,
      onError: Colors.white,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
      outline: AppColors.darkBorder,
      surfaceTint: Colors.transparent,
    ),
    AppColors.darkBackground,
  );

  /// Builds a theme from a color scheme. The font is chosen here, once.
  static ThemeData _build(ColorScheme scheme, Color background) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
    );

    final isLight = scheme.brightness == Brightness.light;
    final muted = isLight ? AppColors.lightTextMuted : AppColors.darkTextMuted;

    // Flutter's defaults first, then your colors, then the SarzMate scale.
    final textTheme = Typography.material2021()
        .englishLike
        .merge(base.textTheme)
        .merge(AppText.styles(muted: muted))
        .apply(fontFamily: fontFamily);

    TextStyle navLabel(bool selected) => TextStyle(
      fontFamily: fontFamily,
      fontSize: 10,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      color: selected ? scheme.primary : muted,
    );

    // One shape and one text style for every button in the app.
    final buttonShape =
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    final buttonText = textTheme.labelLarge;

    return base.copyWith(
      textTheme: textTheme,

      // ---------- Buttons ----------
      // Disabled = a faded version of the normal button. The label keeps its
      // normal color, so it stays readable in light and dark mode.
      // (Sizes stay small here on purpose: full-width buttons set
      // Size.fromHeight(48) themselves, which would break inside a Row.)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.primary.withValues(alpha: 0.55),
          disabledForegroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 44),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.outline),
          minimumSize: const Size(64, 44),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),

      // ---------- Small widgets ----------
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
        isLight ? AppColors.lightPrimary : AppColors.darkBorder,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isLight ? Colors.white : AppColors.darkText,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.outline,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      // Every Divider / VerticalDivider now uses the theme border color.
      dividerTheme: DividerThemeData(color: scheme.outline, space: 1, thickness: 1),

      // ---------- Navigation ----------
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent, // the design has no pill
        labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => navLabel(states.contains(WidgetState.selected)),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? scheme.primary : muted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        useIndicator: false,
        minWidth: 76,
        labelType: NavigationRailLabelType.all,
        selectedIconTheme: IconThemeData(size: 22, color: scheme.primary),
        unselectedIconTheme: IconThemeData(size: 22, color: muted),
        selectedLabelTextStyle: navLabel(true),
        unselectedLabelTextStyle: navLabel(false),
      ),
    );
  }
}