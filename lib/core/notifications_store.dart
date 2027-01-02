import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sarzmate/core/app_settings.dart';
import 'package:sarzmate/core/local_store.dart';
import 'package:sarzmate/core/notification_permission.dart';

enum NotificationKind { game, friend, puzzle, system }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final NotificationKind kind;
  final DateTime createdAt;
  final bool read;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        title: title,
        body: body,
        kind: kind,
        createdAt: createdAt,
        read: read ?? this.read,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'kind': kind.name,
        'createdAt': createdAt.toIso8601String(),
        'read': read,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        kind: NotificationKind.values.firstWhere(
          (e) => e.name == json['kind'],
          orElse: () => NotificationKind.system,
        ),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        read: json['read'] as bool? ?? false,
      );
}

class NotificationsStore {
  NotificationsStore._();

  static const _storageKey = 'app_notifications_v1';

  static final ValueNotifier<List<AppNotification>> items = ValueNotifier([]);

  static int get unreadCount => items.value.where((n) => !n.read).length;

  static void load() {
    final raw = LocalStore.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      items.value = decoded
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      items.value = [];
    }
  }

  static void _save() {
    final encoded = jsonEncode([for (final item in items.value) item.toJson()]);
    LocalStore.setString(_storageKey, encoded);
  }

  static void push({
    required String title,
    required String body,
    NotificationKind kind = NotificationKind.system,
    bool force = false,
    bool systemNotify = true,
  }) {
    if (!force && !AppSettings.notifications.value) return;

    final notification = AppNotification(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      body: body,
      kind: kind,
      createdAt: DateTime.now(),
    );

    items.value = [notification, ...items.value].take(50).toList();
    _save();

    if (systemNotify) {
      unawaited(
        NotificationPermission.showSystemNotification(
          title: title,
          body: body,
          id: notification.id.hashCode & 0x7fffffff,
        ),
      );
    }
  }

  static void markAllRead() {
    if (items.value.every((n) => n.read)) return;
    items.value = [for (final n in items.value) n.copyWith(read: true)];
    _save();
  }

  static void markRead(String id) {
    items.value = [
      for (final n in items.value) n.id == id ? n.copyWith(read: true) : n,
    ];
    _save();
  }

  static void clear() {
    items.value = [];
    LocalStore.remove(_storageKey);
  }
}
