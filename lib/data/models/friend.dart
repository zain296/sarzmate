import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/local_store.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/app_user.dart';

class Friend {
  const Friend(
    this.name,
    this.rating, {
    this.id = '',
    this.playerCode = '',
    this.avatarUrl = '',
    this.online = true,
  });

  final String id;
  final String name;
  final int rating;
  final String playerCode;
  final String avatarUrl;
  final bool online;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rating': rating,
        'playerCode': playerCode,
        'avatarUrl': avatarUrl,
        'online': online,
      };

  factory Friend.fromJson(Map<String, dynamic> json) => Friend(
        json['name'] as String? ?? '',
        (json['rating'] as num?)?.toInt() ?? 1200,
        id: json['id'] as String? ?? '',
        playerCode: json['playerCode'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String? ?? '',
        online: json['online'] as bool? ?? true,
      );
}

/// 1302 -> "1,302"
String fmtRating(int n) => n
    .toString()
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

/// Persistent friends store backed by [LocalStore] and Supabase `profiles`
/// search for finding real players.
class FriendsStore {
  FriendsStore._();

  static const _storageKey = 'friends_list_v1';

  static final ValueNotifier<List<Friend>> friends = ValueNotifier([]);

  static void load() {
    final raw = LocalStore.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      friends.value = decoded
          .map((e) => Friend.fromJson(e as Map<String, dynamic>))
          .where((f) => f.name.isNotEmpty)
          .toList();
    } catch (_) {
      friends.value = [];
    }
  }

  static void _save() {
    final encoded = jsonEncode([for (final f in friends.value) f.toJson()]);
    LocalStore.setString(_storageKey, encoded);
  }

  static bool has(String name) =>
      friends.value.any((f) => f.name.toLowerCase() == name.toLowerCase());

  static void add(Friend f) {
    if (has(f.name)) return;
    friends.value = [...friends.value, f];
    _save();
    NotificationsStore.push(
      title: 'Friend added',
      body: '@${f.name} is now in your friends list.',
      kind: NotificationKind.friend,
    );
  }

  static void remove(String name) {
    friends.value = friends.value
        .where((f) => f.name.toLowerCase() != name.toLowerCase())
        .toList();
    _save();
  }

  static void clear() {
    friends.value = [];
    LocalStore.remove(_storageKey);
  }

  /// Strips leading '@' and dangerous PostgREST filter delimiters.
  static String normalizeSearchQuery(String query) {
    var clean = query.trim();
    if (clean.startsWith('@')) clean = clean.substring(1).trim();
    return clean.replaceAll(RegExp(r'[,()%]'), '');
  }

  /// Queries real players using the RLS-safe `search_players` RPC first
  /// (matches username, full_name, AND player_code), with direct fallback.
  static Future<List<Friend>> searchPlayers(String query) async {
    if (!AppConfig.isConfigured) return const [];

    final clean = normalizeSearchQuery(query);
    final db = Supabase.instance.client;
    final myId = CurrentUser.value?.id;

    // 1. Preferred: SECURITY DEFINER RPC (works even if profiles RLS is strict).
    try {
      final rows = await db.rpc(
        'search_players',
        params: {'p_query': clean},
      ) as List<dynamic>;
      return [
        for (final raw in rows)
          () {
            final row = Map<String, dynamic>.from(raw as Map);
            final full = (row['full_name'] as String?)?.trim() ?? '';
            final username = (row['username'] as String?) ?? 'player';
            return Friend(
              username.isNotEmpty ? username : (full.isNotEmpty ? full : 'player'),
              (row['rapid_rating'] as num?)?.toInt() ?? 1200,
              id: (row['id'] as String?) ?? '',
              playerCode: (row['player_code'] as String?) ?? '',
              avatarUrl: (row['avatar_url'] as String?) ?? '',
            );
          }(),
      ];
    } catch (_) {
      // Fallback if migration 003 hasn't been executed yet.
    }

    try {
      var req = db
          .from('profiles')
          .select('id, username, full_name, rapid_rating, player_code');

      if (myId != null && myId.isNotEmpty) {
        req = req.neq('id', myId);
      }
      if (clean.isNotEmpty) {
        req = req.or(
          'username.ilike.%$clean%,full_name.ilike.%$clean%,player_code.ilike.%$clean%',
        );
      }

      final rows = await req.order('rapid_rating', ascending: false).limit(30);
      return [
        for (final row in rows)
          Friend(
            (row['username'] as String?) ??
                (row['full_name'] as String?) ??
                'player',
            (row['rapid_rating'] as num?)?.toInt() ?? 1200,
            id: (row['id'] as String?) ?? '',
            playerCode: (row['player_code'] as String?) ?? '',
          ),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Sends a real friend request in Supabase and adds a local notification.
  static Future<void> sendFriendRequest(Friend target) async {
    if (!AppConfig.isConfigured || target.id.isEmpty) {
      add(target);
      return;
    }
    await Supabase.instance.client.rpc(
      'send_friend_request',
      params: {'p_receiver_id': target.id},
    );
    add(target);
  }

  /// Checks for pending incoming friend requests and surfaces them in
  /// [NotificationsStore] so the player is notified in-app.
  static Future<void> syncIncomingRequests() async {
    final myId = CurrentUser.value?.id;
    if (!AppConfig.isConfigured || myId == null || myId.isEmpty) return;
    try {
      final rows = await Supabase.instance.client
          .from('friend_requests')
          .select('id, sender_id, status')
          .eq('receiver_id', myId)
          .eq('status', 'pending')
          .limit(20);
      final seen = NotificationsStore.items.value
          .map((n) => n.body)
          .toSet();
      for (final row in rows) {
        final senderId = row['sender_id'] as String? ?? '';
        if (senderId.isEmpty) continue;
        final marker = 'Player $senderId sent you a friend request.';
        if (seen.any((b) => b.contains(senderId))) continue;
        NotificationsStore.push(
          title: 'New friend request',
          body: marker,
          kind: NotificationKind.friend,
        );
      }
    } catch (_) {
      // Quietly ignore if migration 002 hasn't been applied yet or offline.
    }
  }
}
