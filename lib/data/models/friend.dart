import 'package:flutter/foundation.dart';

class Friend {
  const Friend(this.name, this.rating, {this.online = true});
  final String name;
  final int rating;
  final bool online;
}

/// 1302 -> "1,302"
String fmtRating(int n) => n
    .toString()
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

/// Friends live in memory for now. Phase 6c / 7 saves them for real.
class FriendsStore {
  FriendsStore._();

  static final ValueNotifier<List<Friend>> friends =
  ValueNotifier(const [Friend('aara_knight', 1302)]);

  /// Fake player directory used by the search screen.
  static const directory = [
    Friend('aara_knight', 1302),
    Friend('MateMaster', 1187, online: false),
    Friend('royal_rook', 1240),
    Friend('ChessNova', 1355),
    Friend('pawn_storm', 1098, online: false),
    Friend('EndgameEli', 1410),
    Friend('knightrider', 1166),
    Friend('QueenGambit', 1520, online: false),
    Friend('sara_knight', 1265),
  ];

  static bool has(String name) => friends.value.any((f) => f.name == name);

  static void add(Friend f) {
    if (!has(f.name)) friends.value = [...friends.value, f];
  }
}