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

class FriendRequest {
  const FriendRequest({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRating,
    this.senderAvatarUrl = '',
    this.playerCode = '',
  });

  final String id;
  final String senderId;
  final String senderName;
  final int senderRating;
  final String senderAvatarUrl;
  final String playerCode;
}

/// 1302 -> "1,302"
String fmtRating(int n) => n
    .toString()
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

/// Persistent friends store backed by [LocalStore] and Supabase `profiles`
/// and `friend_requests`.
class FriendsStore {
  FriendsStore._();

  static const _storageKey = 'friends_list_v1';
  static final Set<String> _notifiedRequestIds = {};

  static final ValueNotifier<List<Friend>> friends = ValueNotifier([]);
  static final ValueNotifier<List<FriendRequest>> incomingRequests =
      ValueNotifier(const []);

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
  }

  static void remove(String name) {
    friends.value = friends.value
        .where((f) => f.name.toLowerCase() != name.toLowerCase())
        .toList();
    _save();
  }

  static void clear() {
    friends.value = [];
    incomingRequests.value = const [];
    _notifiedRequestIds.clear();
    LocalStore.remove(_storageKey);
  }

  /// Strips leading '@' and dangerous PostgREST filter delimiters.
  static String normalizeSearchQuery(String query) {
    var clean = query.trim();
    if (clean.startsWith('@')) clean = clean.substring(1).trim();
    return clean.replaceAll(RegExp(r'[,()%]'), '');
  }

  /// Queries real players using the RLS-safe `search_players` RPC first.
  static Future<List<Friend>> searchPlayers(String query) async {
    if (!AppConfig.isConfigured) return const [];

    final clean = normalizeSearchQuery(query);
    final db = Supabase.instance.client;
    final myId = CurrentUser.value?.id;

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

  /// Sends a real friend request in Supabase. Only adds immediately to the
  /// local list if the server auto-accepted a mutual request.
  static Future<String> sendFriendRequest(Friend target) async {
    if (!AppConfig.isConfigured || target.id.isEmpty) {
      add(target);
      return 'accepted';
    }
    final res = await Supabase.instance.client.rpc(
      'send_friend_request',
      params: {'p_receiver_id': target.id},
    );
    final row = Map<String, dynamic>.from(res as Map);
    final status = (row['status'] as String?) ?? 'pending';
    if (status == 'accepted') {
      add(target);
      NotificationsStore.push(
        title: 'Friend added',
        body: 'You and @${target.name} are now friends!',
        kind: NotificationKind.friend,
      );
    } else {
      NotificationsStore.push(
        title: 'Friend request sent',
        body: 'Waiting for @${target.name} to accept.',
        kind: NotificationKind.friend,
        systemNotify: false,
      );
    }
    return status;
  }

  /// Accepts or declines an incoming friend request on Supabase.
  static Future<bool> respondToRequest(
    FriendRequest request, {
    required bool accept,
  }) async {
    if (!AppConfig.isConfigured) return false;
    try {
      await Supabase.instance.client.rpc(
        'respond_friend_request',
        params: {
          'p_request_id': request.id,
          'p_accept': accept,
        },
      );
      incomingRequests.value = incomingRequests.value
          .where((r) => r.id != request.id)
          .toList();
      if (accept) {
        add(Friend(
          request.senderName,
          request.senderRating,
          id: request.senderId,
          playerCode: request.playerCode,
          avatarUrl: request.senderAvatarUrl,
        ));
        NotificationsStore.push(
          title: 'Friend request accepted',
          body: 'You and @${request.senderName} are now friends.',
          kind: NotificationKind.friend,
          systemNotify: false,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> _fetchProfile(String userId) async {
    if (userId.isEmpty) return null;
    try {
      final row = await Supabase.instance.client
          .from('profiles')
          .select('id, username, full_name, rapid_rating, player_code, avatar_url')
          .eq('id', userId)
          .single();
      return Map<String, dynamic>.from(row);
    } catch (_) {
      return null;
    }
  }

  /// Syncs both incoming pending friend requests and accepted friendships.
  static Future<void> syncIncomingRequests() async {
    final myId = CurrentUser.value?.id;
    if (!AppConfig.isConfigured || myId == null || myId.isEmpty) return;
    final db = Supabase.instance.client;
    try {
      // 1. Incoming pending requests.
      final pendingRows = await db
          .from('friend_requests')
          .select('id, sender_id, status')
          .eq('receiver_id', myId)
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(20);

      final parsed = <FriendRequest>[];
      for (final row in pendingRows) {
        final reqId = row['id'] as String? ?? '';
        final senderId = row['sender_id'] as String? ?? '';
        if (reqId.isEmpty || senderId.isEmpty) continue;
        final profile = await _fetchProfile(senderId);
        final name = (profile?['username'] as String?)?.trim().isNotEmpty == true
            ? (profile!['username'] as String).trim()
            : ((profile?['full_name'] as String?)?.trim() ?? 'player');
        final rating = (profile?['rapid_rating'] as num?)?.toInt() ?? 1200;
        final code = (profile?['player_code'] as String?) ?? '';
        final avatar = (profile?['avatar_url'] as String?) ?? '';
        final fr = FriendRequest(
          id: reqId,
          senderId: senderId,
          senderName: name,
          senderRating: rating,
          senderAvatarUrl: avatar,
          playerCode: code,
        );
        parsed.add(fr);

        if (_notifiedRequestIds.add(reqId)) {
          NotificationsStore.push(
            title: 'New friend request',
            body: '@$name sent you a friend request. Open Friends or Notifications to accept.',
            kind: NotificationKind.friend,
          );
        }
      }
      incomingRequests.value = parsed;

      // 2. Accepted friendships (so senders also see newly accepted friends).
      final acceptedRows = await db
          .from('friend_requests')
          .select('sender_id, receiver_id')
          .eq('status', 'accepted')
          .or('sender_id.eq.$myId,receiver_id.eq.$myId')
          .limit(50);

      var changed = false;
      final list = List<Friend>.from(friends.value);
      for (final row in acceptedRows) {
        final sId = row['sender_id'] as String? ?? '';
        final rId = row['receiver_id'] as String? ?? '';
        final otherId = sId == myId ? rId : sId;
        if (otherId.isEmpty) continue;
        if (list.any((f) => f.id == otherId)) continue;
        final profile = await _fetchProfile(otherId);
        if (profile == null) continue;
        final name = (profile['username'] as String?)?.trim().isNotEmpty == true
            ? (profile['username'] as String).trim()
            : ((profile['full_name'] as String?)?.trim() ?? 'player');
        if (list.any((f) => f.name.toLowerCase() == name.toLowerCase())) continue;
        list.add(Friend(
          name,
          (profile['rapid_rating'] as num?)?.toInt() ?? 1200,
          id: otherId,
          playerCode: (profile['player_code'] as String?) ?? '',
          avatarUrl: (profile['avatar_url'] as String?) ?? '',
        ));
        changed = true;
      }
      if (changed) {
        friends.value = list;
        _save();
      }
    } catch (_) {
      // Quietly ignore if offline or migrations not yet applied.
    }
  }
}
