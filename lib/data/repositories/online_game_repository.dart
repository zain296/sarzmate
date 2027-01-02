import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/online_game.dart';

/// Active daily game paired with opponent display summary for the Home card.
class ActiveDailyGameItem {
  const ActiveDailyGameItem({
    required this.game,
    required this.mySide,
    required this.opponentName,
    required this.opponentRating,
  });

  final OnlineGame game;
  final String mySide;
  final String opponentName;
  final int opponentRating;

  bool get isMyTurn => game.turn == mySide;
}

/// Global store of active 1-day (daily) online games shown on Home above Friends.
class DailyGamesStore {
  DailyGamesStore._();

  static final ValueNotifier<List<ActiveDailyGameItem>> games =
      ValueNotifier(const []);

  static void clear() => games.value = const [];
}

/// Repository for SarzMate's real server-backed online multiplayer & challenges.
class OnlineGameRepository {
  SupabaseClient get _db => Supabase.instance.client;

  Future<OnlineGame> findOrCreateGame({
    required int minutes,
    int incrementSeconds = 0,
  }) async {
    final res = await _db.rpc(
      'find_or_create_online_game',
      params: {
        'p_minutes': minutes,
        'p_increment': incrementSeconds,
      },
    );
    return OnlineGame.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<void> cancelWaitingGame(String gameId) async {
    await _db.rpc('cancel_waiting_game', params: {'p_game_id': gameId});
  }

  Future<OnlineGame> fetchGame(String gameId) async {
    final row = await _db
        .from('online_games')
        .select()
        .eq('id', gameId)
        .single();
    return OnlineGame.fromJson(Map<String, dynamic>.from(row));
  }

  Future<OnlineGame> submitMove({
    required String gameId,
    required String fen,
    required String san,
    required String nextTurn,
  }) async {
    final res = await _db.rpc(
      'submit_online_move',
      params: {
        'p_game_id': gameId,
        'p_fen': fen,
        'p_san': san,
        'p_next_turn': nextTurn,
      },
    );
    return OnlineGame.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<OnlineGame> finishGame({
    required String gameId,
    required String winner, // 'w' | 'b' | 'draw'
    required String reason,
  }) async {
    final res = await _db.rpc(
      'finish_online_game',
      params: {
        'p_game_id': gameId,
        'p_winner': winner,
        'p_reason': reason,
      },
    );
    return OnlineGame.fromJson(Map<String, dynamic>.from(res as Map));
  }

  // -------------------- Direct Player Challenges --------------------

  Future<GameChallenge> sendChallenge({
    required String receiverId,
    required int minutes,
    int incrementSeconds = 0,
  }) async {
    final res = await _db.rpc(
      'send_game_challenge',
      params: {
        'p_receiver_id': receiverId,
        'p_minutes': minutes,
        'p_increment': incrementSeconds,
      },
    );
    return GameChallenge.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<GameChallenge> respondChallenge({
    required String challengeId,
    required bool accept,
  }) async {
    final res = await _db.rpc(
      'respond_game_challenge',
      params: {
        'p_challenge_id': challengeId,
        'p_accept': accept,
      },
    );
    return GameChallenge.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<void> cancelChallenge(String challengeId) async {
    await _db.rpc('cancel_game_challenge', params: {'p_challenge_id': challengeId});
  }

  Future<GameChallenge> fetchChallenge(String challengeId) async {
    final row = await _db
        .from('game_challenges')
        .select()
        .eq('id', challengeId)
        .single();
    return GameChallenge.fromJson(Map<String, dynamic>.from(row));
  }

  Future<List<GameChallenge>> fetchIncomingPendingChallenges() async {
    final myId = CurrentUser.value?.id;
    if (!AppConfig.isConfigured || myId == null || myId.isEmpty) return const [];
    try {
      final rows = await _db
          .from('game_challenges')
          .select()
          .eq('receiver_id', myId)
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(10);
      final out = <GameChallenge>[];
      for (final raw in rows) {
        final row = Map<String, dynamic>.from(raw);
        final senderId = row['sender_id'] as String? ?? '';
        final mins = (row['minutes'] as num?)?.toInt() ?? 10;
        final sender = await fetchPlayerSummary(senderId, minutes: mins);
        out.add(GameChallenge.fromJson(
          row,
          senderName: sender.name,
          senderRating: sender.rating,
        ));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// Fetches a player's display name and rating pool by ID, with a safe timeout
  /// so starting a paired match can never stall indefinitely.
  Future<({String name, int rating})> fetchPlayerSummary(
    String userId, {
    required int minutes,
  }) async {
    if (userId.isEmpty) return (name: 'Opponent', rating: 1200);
    try {
      final row = await _db
          .from('profiles')
          .select('username, full_name, bullet_rating, blitz_rating, rapid_rating')
          .eq('id', userId)
          .single()
          .timeout(const Duration(seconds: 4));
      final fullName = (row['full_name'] as String?)?.trim() ?? '';
      final username = (row['username'] as String?) ?? 'Opponent';
      final name = fullName.isNotEmpty ? fullName : username;
      final int rating = minutes <= 2
          ? ((row['bullet_rating'] as num?)?.toInt() ?? 1200)
          : minutes <= 5
              ? ((row['blitz_rating'] as num?)?.toInt() ?? 1200)
              : ((row['rapid_rating'] as num?)?.toInt() ?? 1200);
      return (name: name, rating: rating);
    } catch (_) {
      return (name: 'Opponent', rating: 1200);
    }
  }

  /// Loads all active 1-day (daily) games for the signed-in user and updates
  /// [DailyGamesStore.games] so Home displays them above Friends.
  Future<void> syncMyDailyGames() async {
    final myId = CurrentUser.value?.id;
    if (!AppConfig.isConfigured || myId == null || myId.isEmpty) return;
    try {
      final rows = await _db
          .from('online_games')
          .select()
          .eq('status', 'active')
          .gte('minutes', 1440)
          .or('white_id.eq.$myId,black_id.eq.$myId')
          .order('updated_at', ascending: false)
          .limit(20);

      final items = <ActiveDailyGameItem>[];
      for (final raw in rows) {
        final g = OnlineGame.fromJson(Map<String, dynamic>.from(raw));
        final mySide = g.whiteId == myId ? 'w' : 'b';
        final oppId = mySide == 'w' ? (g.blackId ?? '') : g.whiteId;
        final opp = await fetchPlayerSummary(oppId, minutes: g.minutes);
        items.add(ActiveDailyGameItem(
          game: g,
          mySide: mySide,
          opponentName: opp.name,
          opponentRating: opp.rating,
        ));
      }
      DailyGamesStore.games.value = items;
    } catch (_) {
      // Quietly ignore if offline or migration hasn't run yet.
    }
  }

  /// Checks active online / daily games and notifies the user whenever it is
  /// their turn (a new move has been received).
  Future<void> syncMyTurnNotifications() async {
    final myId = CurrentUser.value?.id;
    if (!AppConfig.isConfigured || myId == null || myId.isEmpty) return;
    try {
      final rows = await _db
          .from('online_games')
          .select()
          .eq('status', 'active')
          .or('white_id.eq.$myId,black_id.eq.$myId')
          .limit(20);

      final seenBodies = NotificationsStore.items.value
          .map((n) => n.body)
          .toSet();

      for (final raw in rows) {
        final g = OnlineGame.fromJson(Map<String, dynamic>.from(raw));
        final mySide = g.whiteId == myId ? 'w' : 'b';
        if (g.turn != mySide || g.moves.isEmpty) continue;
        final lastMove = g.moves.last;
        final body = g.isDaily
            ? 'Daily game (${g.id.substring(0, 6)}): opponent played $lastMove. Your turn (24h left).'
            : 'Online game (${g.id.substring(0, 6)}): opponent played $lastMove. Your turn!';
        if (seenBodies.contains(body)) continue;
        NotificationsStore.push(
          title: g.isDaily ? 'Daily move received' : 'Your turn online',
          body: body,
          kind: NotificationKind.game,
        );
      }
    } catch (_) {
      // Quietly ignore if offline or migration 001/003 not yet applied.
    }
  }
}
