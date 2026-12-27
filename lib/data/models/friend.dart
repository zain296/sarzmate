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
    this.online = true,
  });

  final String id;
  final String name;
  final int rating;
  final String playerCode;
  final bool online;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rating': rating,
        'playerCode': playerCode,
        'online': online,
      };

  factory Friend.fromJson(Map<String, dynamic> json) => Friend(
        json['name'] as String? ?? '',
        (json['rating'] as num?)?.toInt() ?? 1200,
        id: json['id'] as String? ?? '',
        playerCode: json['playerCode'] as String? ?? '',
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

  /// Queries real players from Supabase `profiles`.
  static Future<List<Friend>> searchPlayers(String query) async {
    if (!AppConfig.isConfigured) return const [];

    final trimmed = query.trim();
    final db = Supabase.instance.client;
    final myId = CurrentUser.value?.id;

    try {
      var req = db
          .from('profiles')
          .select('id, username, rapid_rating, player_code, username_set')
          .eq('username_set', true);

      if (myId != null && myId.isNotEmpty) {
        req = req.neq('id', myId);
      }
      if (trimmed.isNotEmpty) {
        req = req.ilike('username', '%$trimmed%');
      }

      final rows = await req.order('rapid_rating', ascending: false).limit(25);
      return [
        for (final row in rows)
          Friend(
            (row['username'] as String?) ?? 'player',
            (row['rapid_rating'] as num?)?.toInt() ?? 1200,
            id: (row['id'] as String?) ?? '',
            playerCode: (row['player_code'] as String?) ?? '',
          ),
      ];
    } catch (_) {
      return const [];
    }
  }
}
