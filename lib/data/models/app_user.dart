import 'package:flutter/foundation.dart';

/// The signed-in player. It is built from one row of the `profiles` table.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.username,
    required this.usernameSet,
    this.fullName = '',
    this.playerCode = '',
    this.bulletRating = 1200,
    this.blitzRating = 1200,
    this.rapidRating = 1200,
    this.puzzleRating = 1200,
    this.bestRapidRating = 1200,
    this.gamesPlayed = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
  });

  final String id;
  final String email;
  final String username;

  /// False until the player has chosen a real username (the first one is temporary).
  final bool usernameSet;
  final String fullName;
  final String playerCode; // "SM-482917"

  final int bulletRating;
  final int blitzRating;
  final int rapidRating;
  final int puzzleRating;
  final int bestRapidRating;

  final int gamesPlayed;
  final int wins;
  final int losses;
  final int draws;

  /// Builds a user from a `profiles` row (column names use snake_case).
  factory AppUser.fromProfile(Map<String, dynamic> row, {required String email}) {
    int number(String key, [int fallback = 0]) =>
        (row[key] as num?)?.toInt() ?? fallback;

    return AppUser(
      id: row['id'] as String,
      email: email,
      username: row['username'] as String,
      usernameSet: (row['username_set'] as bool?) ?? false,
      fullName: (row['full_name'] as String?) ?? '',
      playerCode: (row['player_code'] as String?) ?? '',
      bulletRating: number('bullet_rating', 1200),
      blitzRating: number('blitz_rating', 1200),
      rapidRating: number('rapid_rating', 1200),
      puzzleRating: number('puzzle_rating', 1200),
      bestRapidRating: number('best_rapid_rating', 1200),
      gamesPlayed: number('games_played'),
      wins: number('wins'),
      losses: number('losses'),
      draws: number('draws'),
    );
  }

  /// The name to show: the full name, or the username if there is none.
  String get displayName => fullName.trim().isNotEmpty ? fullName.trim() : username;

  String get firstName => displayName.split(' ').first;

  int get winRate => gamesPlayed == 0 ? 0 : (wins * 100 / gamesPlayed).round();
}

/// Who is signed in right now. null = guest (no account).
/// Screens listen to it, so they update when the user signs in or out.
class CurrentUser {
  CurrentUser._();

  static final ValueNotifier<AppUser?> user = ValueNotifier(null);

  static AppUser? get value => user.value;
  static bool get isSignedIn => user.value != null;
}