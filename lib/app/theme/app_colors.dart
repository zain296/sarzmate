import 'package:material_ui/material_ui.dart';
class AppColors {
  AppColors._();

  // Light theme
  static const lightBackground = Color(0xFFF3F4EF);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFDCDFD5);
  static const lightPrimary = Color(0xFF0E4434);
  static const lightSelected = Color(0xFF175946);
  static const lightIconTint = Color(0xFFE0EDE7);
  static const lightText = Color(0xFF131D18);
  static const lightTextMuted = Color(0xFF56635C);

  // Dark theme (richer contrast & softer surface separation)
  static const darkTextMuted = Color(0xFF9AB0A5);
  static const darkBackground = Color(0xFF0E1512);
  static const darkSurface = Color(0xFF16221C);
  static const darkBorder = Color(0xFF273B32);
  static const darkPrimary = Color(0xFF72CFA6);
  static const darkText = Color(0xFFF5F7F6);

  // Semantic feedback surfaces & text (tuned for AA+ contrast in both modes)
  static const lightSuccessBg = Color(0xFFE0F4EB);
  static const lightSuccessText = Color(0xFF0F6344);
  static const darkSuccessBg = Color(0xFF153427);
  static const darkSuccessText = Color(0xFF7CE0B5);

  static const lightErrorBg = Color(0xFFFCE8E6);
  static const lightErrorText = Color(0xFF9C221B);
  static const darkErrorBg = Color(0xFF3A1D1B);
  static const darkErrorText = Color(0xFFFF9A93);

  static const lightWarningBg = Color(0xFFFFF3DC);
  static const lightWarningText = Color(0xFF8A5000);
  static const darkWarningBg = Color(0xFF352811);
  static const darkWarningText = Color(0xFFFFCA73);

  // Same in both themes
  static const success = Color(0xFF34A879);
  static const amber = Color(0xFFE49A45);
  static const lossRed = Color(0xFFC23A30);
  static const boardLight = Color(0xFFEEEED2);
  static const boardDark = Color(0xFF729556);
  // Game screen panel colors (same in both themes)
  static const gamePanel = Color(0xFF0D3328);
  static const gameCard = Color(0xFF1A473A);
  static const gameCardDark = Color(0xFF0A2920);
  static const clockBlackSide = Color(0xFF57615B);
  static const clockWhiteSide = Color(0xFFFDFCF7);
}
