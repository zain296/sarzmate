import 'package:flutter/foundation.dart';

enum PuzzleOutcome { solved, failed, skipped }

class PuzzleAttempt {
  const PuzzleAttempt({
    required this.theme,
    required this.rating,
    required this.outcome,
    required this.when,
  });
  final String theme;
  final int rating;
  final PuzzleOutcome outcome;
  final DateTime when;
}

/// Kept in memory for now. Phase 6c saves it on the phone.
class PuzzleHistory {
  PuzzleHistory._();

  static final ValueNotifier<List<PuzzleAttempt>> attempts = ValueNotifier([]);

  static void add(PuzzleAttempt a) {
    attempts.value = [a, ...attempts.value]; // newest first
  }
}