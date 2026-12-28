import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sarzmate/core/local_store.dart';

/// The signed-in player. It is built from one row of the `profiles` table.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.username,
    required this.usernameSet,
    this.fullName = '',
    this.playerCode = '',
    this.avatarUrl = '',
    this.bulletRating = 1200,
    this.blitzRating = 1200,
    this.rapidRating = 1200,
    this.puzzleRating = 1200,
    this.bestRapidRating = 1200,
    this.gamesPlayed = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.profileLoadFailed = false,
  });

  final String id;
  final String email;
  final String username;

  /// False until the player has chosen a real username (the first one is temporary).
  final bool usernameSet;
  final String fullName;
  final String playerCode; // "SM-482917"
  final String avatarUrl; // "piece:wK", "https://...", or "" for initials

  final int bulletRating;
  final int blitzRating;
  final int rapidRating;
  final int puzzleRating;
  final int bestRapidRating;

  final int gamesPlayed;
  final int wins;
  final int losses;
  final int draws;

  /// True when the profile fetch failed (e.g. offline) and no cached copy existed.
  /// Prevents existing users from being mistakenly routed to ChooseUsernameScreen.
  final bool profileLoadFailed;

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
      avatarUrl: (row['avatar_url'] as String?) ?? '',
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'username': username,
        'username_set': usernameSet,
        'full_name': fullName,
        'player_code': playerCode,
        'avatar_url': avatarUrl,
        'bullet_rating': bulletRating,
        'blitz_rating': blitzRating,
        'rapid_rating': rapidRating,
        'puzzle_rating': puzzleRating,
        'best_rapid_rating': bestRapidRating,
        'games_played': gamesPlayed,
        'wins': wins,
        'losses': losses,
        'draws': draws,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser.fromProfile(
        json,
        email: (json['email'] as String?) ?? '',
      );

  AppUser copyWith({String? fullName, String? avatarUrl}) => AppUser(
        id: id,
        email: email,
        username: username,
        usernameSet: usernameSet,
        fullName: fullName ?? this.fullName,
        playerCode: playerCode,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        bulletRating: bulletRating,
        blitzRating: blitzRating,
        rapidRating: rapidRating,
        puzzleRating: puzzleRating,
        bestRapidRating: bestRapidRating,
        gamesPlayed: gamesPlayed,
        wins: wins,
        losses: losses,
        draws: draws,
        profileLoadFailed: profileLoadFailed,
      );

  /// The name to show: the full name, or the username if there is none.
  String get displayName => fullName.trim().isNotEmpty ? fullName.trim() : username;

  String get firstName => displayName.split(' ').first;

  int get winRate => gamesPlayed == 0 ? 0 : (wins * 100 / gamesPlayed).round();
}

/// Who is signed in right now. null = guest (no account).
/// Screens listen to it, so they update when the user signs in or out.
class CurrentUser {
  CurrentUser._();

  static const _cacheKey = 'cached_profile_v1';

  static final ValueNotifier<AppUser?> user = ValueNotifier(null);

  static AppUser? get value => user.value;
  static bool get isSignedIn => user.value != null;

  static void saveCache(AppUser u) {
    if (u.profileLoadFailed) return;
    LocalStore.setString(_cacheKey, jsonEncode(u.toJson()));
  }

  static AppUser? loadCache(String expectedId) {
    final raw = LocalStore.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final cached = AppUser.fromJson(decoded);
      if (cached.id != expectedId) return null;
      return cached;
    } catch (_) {
      return null;
    }
  }

  static void clearCache() {
    LocalStore.remove(_cacheKey);
  }
}