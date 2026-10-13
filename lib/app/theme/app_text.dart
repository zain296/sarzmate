import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';

/// The SarzMate type scale, estimated from the design screenshots.
/// Each design role is mapped onto one of Flutter's built-in text slots.
class AppText {
  AppText._();

  static TextTheme styles({required Color muted}) {
    return TextTheme(
      // Login hero headline
      headlineLarge: const TextStyle(
          fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.15),
      // Screen titles
      headlineMedium: const TextStyle(
          fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4, height: 1.2),
      // Stat numbers
      headlineSmall: const TextStyle(
          fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2),
      // Card titles
      titleLarge: const TextStyle(
          fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2),
      // List titles
      titleMedium: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, height: 1.3),
      // Body
      bodyMedium: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w400, height: 1.4),
      // Captions (muted)
      bodySmall: TextStyle(
          fontSize: 10.5, fontWeight: FontWeight.w400, height: 1.35, color: muted),
      // Buttons
      labelLarge: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
      // Chips
      labelMedium: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
      // Overlines (muted, write the text in capitals)
      labelSmall: TextStyle(
          fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: 1.2, color: muted),
      // Clock digits (tabular figures keep the digits the same width)
      displayLarge: const TextStyle(
          fontSize: 60,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
          fontFeatures: [FontFeature.tabularFigures()]),
    );
  }
}