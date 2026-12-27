import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sarzmate/core/local_store.dart';

enum MatchResult { won, lost, draw }

class MatchRecord {
  const MatchRecord({
    required this.opponent,
    required this.mode,
    required this.timeLabel,
    required this.result,
    required this.ratingChange,
    required this.playedAt,
    this.moves = const [],
  });

  final String opponent;
  final String mode; // Bot / Practice / Online / LAN
  final String timeLabel; // "10 min" or "Untimed"
  final MatchResult result;
  final int ratingChange;
  final DateTime playedAt;
  final List<String> moves;

  String get date {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(playedAt.year, playedAt.month, playedAt.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) {
      final hh = playedAt.hour.toString().padLeft(2, '0');
      final mm = playedAt.minute.toString().padLeft(2, '0');
      return 'Today, $hh:$mm';
    }
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    return '${playedAt.day}/${playedAt.month}/${playedAt.year}';
  }

  Map<String, dynamic> toJson() => {
        'opponent': opponent,
        'mode': mode,
        'timeLabel': timeLabel,
        'result': result.name,
        'ratingChange': ratingChange,
        'playedAt': playedAt.toIso8601String(),
        'moves': moves,
      };

  factory MatchRecord.fromJson(Map<String, dynamic> json) => MatchRecord(
        opponent: json['opponent'] as String? ?? 'Opponent',
        mode: json['mode'] as String? ?? 'Game',
        timeLabel: json['timeLabel'] as String? ?? 'Untimed',
        result: MatchResult.values.firstWhere(
          (e) => e.name == json['result'],
          orElse: () => MatchResult.draw,
        ),
        ratingChange: (json['ratingChange'] as num?)?.toInt() ?? 0,
        playedAt: DateTime.tryParse(json['playedAt'] as String? ?? '') ??
            DateTime.now(),
        moves: [
          for (final m in (json['moves'] as List<dynamic>? ?? const []))
            m.toString(),
        ],
      );
}

class MatchHistoryStore {
  MatchHistoryStore._();

  static const _storageKey = 'match_history_v1';

  static final ValueNotifier<List<MatchRecord>> matches = ValueNotifier([]);

  static void load() {
    final raw = LocalStore.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      matches.value = decoded
          .map((e) => MatchRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      matches.value = [];
    }
  }

  static void add(MatchRecord record) {
    matches.value = [record, ...matches.value].take(100).toList();
    final encoded = jsonEncode([for (final m in matches.value) m.toJson()]);
    LocalStore.setString(_storageKey, encoded);
  }

  static void clear() {
    matches.value = [];
    LocalStore.remove(_storageKey);
  }
}

class SavedGame {
  const SavedGame({
    required this.label,
    required this.title,
    required this.whiteName,
    required this.whiteSub,
    required this.blackName,
    required this.blackSub,
    required this.fen,
    required this.youSide,
    required this.vsBot,
    required this.botLevel,
    required this.minutes,
    required this.increment,
    required this.moveCount,
    this.startFen,
    this.moves = const [],
    this.whiteMs,
    this.blackMs,
  });

  final String label;
  final String title;
  final String whiteName;
  final String whiteSub;
  final String blackName;
  final String blackSub;
  final String fen;
  final String youSide;
  final bool vsBot;
  final int botLevel;
  final int minutes;
  final int increment;
  final int moveCount;
  final String? startFen;
  final List<String> moves;
  final int? whiteMs;
  final int? blackMs;

  Map<String, dynamic> toJson() => {
        'label': label,
        'title': title,
        'whiteName': whiteName,
        'whiteSub': whiteSub,
        'blackName': blackName,
        'blackSub': blackSub,
        'fen': fen,
        'youSide': youSide,
        'vsBot': vsBot,
        'botLevel': botLevel,
        'minutes': minutes,
        'increment': increment,
        'moveCount': moveCount,
        'startFen': startFen,
        'moves': moves,
        'whiteMs': whiteMs,
        'blackMs': blackMs,
      };

  factory SavedGame.fromJson(Map<String, dynamic> json) => SavedGame(
        label: json['label'] as String? ?? 'SAVED GAME',
        title: json['title'] as String? ?? 'Chess match',
        whiteName: json['whiteName'] as String? ?? 'White',
        whiteSub: json['whiteSub'] as String? ?? '',
        blackName: json['blackName'] as String? ?? 'Black',
        blackSub: json['blackSub'] as String? ?? '',
        fen: json['fen'] as String? ?? '',
        youSide: json['youSide'] as String? ?? 'w',
        vsBot: json['vsBot'] as bool? ?? true,
        botLevel: (json['botLevel'] as num?)?.toInt() ?? 2,
        minutes: (json['minutes'] as num?)?.toInt() ?? 0,
        increment: (json['increment'] as num?)?.toInt() ?? 0,
        moveCount: (json['moveCount'] as num?)?.toInt() ?? 0,
        startFen: json['startFen'] as String?,
        moves: [
          for (final m in (json['moves'] as List<dynamic>? ?? const []))
            m.toString(),
        ],
        whiteMs: (json['whiteMs'] as num?)?.toInt(),
        blackMs: (json['blackMs'] as num?)?.toInt(),
      );
}

class ActiveGameStore {
  ActiveGameStore._();

  static const _storageKey = 'active_game_v1';

  static final ValueNotifier<SavedGame?> current = ValueNotifier(null);

  static void load() {
    final raw = LocalStore.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if ((decoded['fen'] as String? ?? '').isNotEmpty) {
        current.value = SavedGame.fromJson(decoded);
      }
    } catch (_) {
      current.value = null;
    }
  }

  static void save(SavedGame game) {
    current.value = game;
    LocalStore.setString(_storageKey, jsonEncode(game.toJson()));
  }

  static void clear() {
    if (current.value == null) return;
    current.value = null;
    LocalStore.remove(_storageKey);
  }
}
