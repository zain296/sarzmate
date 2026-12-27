import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/online_game.dart';

/// Repository for SarzMate's real server-backed online multiplayer.
///
/// Uses simple Postgres rows + RPCs + periodic polling fallback so
/// disconnects and timing stay consistent even on flaky mobile connections.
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

  /// Fetches a player's display name and rating pool by ID.
  Future<({String name, int rating})> fetchPlayerSummary(
    String userId, {
    required int minutes,
  }) async {
    try {
      final row = await _db
          .from('profiles')
          .select('username, full_name, bullet_rating, blitz_rating, rapid_rating')
          .eq('id', userId)
          .single();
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
