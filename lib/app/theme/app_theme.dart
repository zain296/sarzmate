import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_text.dart';

class AppTheme {
  AppTheme._();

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

    final muted = scheme.brightness == Brightness.light
        ? AppColors.lightTextMuted
        : AppColors.darkTextMuted;

    // Flutter's defaults first, then your colors, then the SarzMate scale.
    final withSizes = Typography.material2021()
        .englishLike
        .merge(base.textTheme)
        .merge(AppText.styles(muted: muted));

    TextStyle navLabel(bool selected) => GoogleFonts.plusJakartaSans(
      fontSize: 10,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      color: selected ? scheme.primary : muted,
    );

    return base.copyWith(
      textTheme: _withFont(withSizes, GoogleFonts.plusJakartaSans),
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

  /// Applies one font to every text style, one by one.
  static TextTheme _withFont(
      TextTheme theme,
      TextStyle Function({TextStyle? textStyle}) font,
      ) {
    TextStyle? apply(TextStyle? style) =>
        style == null ? null : font(textStyle: style);

    return theme.copyWith(
      displayLarge: apply(theme.displayLarge),
      displayMedium: apply(theme.displayMedium),
      displaySmall: apply(theme.displaySmall),
      headlineLarge: apply(theme.headlineLarge),
      headlineMedium: apply(theme.headlineMedium),
      headlineSmall: apply(theme.headlineSmall),
      titleLarge: apply(theme.titleLarge),
      titleMedium: apply(theme.titleMedium),
      titleSmall: apply(theme.titleSmall),
      bodyLarge: apply(theme.bodyLarge),
      bodyMedium: apply(theme.bodyMedium),
      bodySmall: apply(theme.bodySmall),
      labelLarge: apply(theme.labelLarge),
      labelMedium: apply(theme.labelMedium),
      labelSmall: apply(theme.labelSmall),
    );
  }
}