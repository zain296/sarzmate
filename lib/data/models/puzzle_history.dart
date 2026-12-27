import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sarzmate/core/local_store.dart';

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

  Map<String, dynamic> toJson() => {
        'theme': theme,
        'rating': rating,
        'outcome': outcome.name,
        'when': when.toIso8601String(),
      };

  factory PuzzleAttempt.fromJson(Map<String, dynamic> json) => PuzzleAttempt(
        theme: json['theme'] as String? ?? 'Tactics',
        rating: (json['rating'] as num?)?.toInt() ?? 1000,
        outcome: PuzzleOutcome.values.firstWhere(
          (e) => e.name == json['outcome'],
          orElse: () => PuzzleOutcome.skipped,
        ),
        when: DateTime.tryParse(json['when'] as String? ?? '') ?? DateTime.now(),
      );
}

class PuzzleHistory {
  PuzzleHistory._();

  static const _attemptsKey = 'puzzle_attempts_v1';
  static const _ratingKey = 'puzzle_rating_v1';
  static const _bestStreakKey = 'puzzle_best_streak_v1';

  static final ValueNotifier<List<PuzzleAttempt>> attempts = ValueNotifier([]);
  static final ValueNotifier<int> rating = ValueNotifier(1200);
  static final ValueNotifier<int> bestStreak = ValueNotifier(0);

  static void load() {
    final savedRating = LocalStore.getInt(_ratingKey);
    if (savedRating != null) rating.value = savedRating;

    final savedBest = LocalStore.getInt(_bestStreakKey);
    if (savedBest != null) bestStreak.value = savedBest;

    final raw = LocalStore.getString(_attemptsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      attempts.value = decoded
          .map((e) => PuzzleAttempt.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      attempts.value = [];
    }
  }

  static void add(PuzzleAttempt a, {int? currentStreak}) {
    attempts.value = [a, ...attempts.value].take(100).toList();
    LocalStore.setString(
      _attemptsKey,
      jsonEncode([for (final item in attempts.value) item.toJson()]),
    );

    if (a.outcome == PuzzleOutcome.solved) {
      rating.value += 12;
      LocalStore.setInt(_ratingKey, rating.value);
      if (currentStreak != null && currentStreak > bestStreak.value) {
        bestStreak.value = currentStreak;
        LocalStore.setInt(_bestStreakKey, bestStreak.value);
      }
    } else if (a.outcome == PuzzleOutcome.failed) {
      rating.value = (rating.value - 8).clamp(400, 3000);
      LocalStore.setInt(_ratingKey, rating.value);
    }
  }

  static void clear() {
    attempts.value = [];
    rating.value = 1200;
    bestStreak.value = 0;
    LocalStore.remove(_attemptsKey);
    LocalStore.remove(_ratingKey);
    LocalStore.remove(_bestStreakKey);
  }
}
