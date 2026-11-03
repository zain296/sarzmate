import 'dart:math';
import 'package:chess/chess.dart' show Chess;
import 'package:flutter/foundation.dart';

/// One chess game. Screens listen to it and redraw when it changes.
class ChessGame extends ChangeNotifier {
  ChessGame({String? fen, this.humanSide, this.botPlays = false})
      : _startFen = fen,
        _chess = _create(fen);

  static Chess _create(String? fen) =>
      fen == null ? Chess() : Chess.fromFEN(fen);

  Chess _chess;
  String? _startFen;

  /// Which side the person may move: 'w', 'b', or null for both (practice).
  String? humanSide;

  /// If true, the side the person does NOT control is played by a fake bot.
  final bool botPlays;

  // What the board screen needs to draw.
  String? selected;
  List<String> targets = [];
  String? lastFrom;
  String? lastTo;
  final List<String> sans = [];
  bool flipped = false;
  String? result;

  /// True while paused: nobody can move.
  bool locked = false;

  /// Called after the person makes a move (puzzles use it to check answers).
  void Function(String uci)? onHumanMove;

  bool _disposed = false;
  bool _botThinking = false;
  final _random = Random();

  // ---------- Reading the position ----------

  String get fen => _chess.fen;

  String get turn => fen.split(' ')[1];

  bool get isOver => result != null;

  bool get inCheck => _chess.in_check;

  /// The board as 8 rows (rank 8 first) of 8 strings.
  /// Uppercase = white piece, lowercase = black.
  List<List<String>> get board => parseBoard(fen);

  static List<List<String>> parseBoard(String fen) {
    final board = <List<String>>[];

    for (final row in fen.split(' ').first.split('/')) {
      final line = <String>[];

      for (final ch in row.split('')) {
        final number = int.tryParse(ch);

        if (number != null) {
          line.addAll(List.filled(number, ''));
        } else {
          line.add(ch);
        }
      }

      board.add(line);
    }

    return board;
  }

  bool _isMine(String side) => humanSide == null || humanSide == side;

  /// Can the person pick up this piece right now?
  bool canMovePiece(String piece) {
    final isWhitePiece = piece == piece.toUpperCase();
    return !isOver &&
        !locked &&
        _isMine(turn) &&
        isWhitePiece == (turn == 'w');
  }

  /// Pieces taken so far. Key 'w' = pieces captured BY white, 'b' = BY black.
  Map<String, List<String>> get captured {
    const start = {
      'P': 8,
      'N': 2,
      'B': 2,
      'R': 2,
      'Q': 1,
      'p': 8,
      'n': 2,
      'b': 2,
      'r': 2,
      'q': 1,
    };

    final counts = <String, int>{};

    for (final row in board) {
      for (final piece in row) {
        if (piece.isNotEmpty) {
          counts[piece] = (counts[piece] ?? 0) + 1;
        }
      }
    }

    final byWhite = <String>[];
    final byBlack = <String>[];

    start.forEach((piece, n) {
      final missing = n - (counts[piece] ?? 0);

      for (var i = 0; i < missing; i++) {
        // A missing white piece was taken by black, and vice versa.
        if (piece == piece.toUpperCase()) {
          byBlack.add(piece);
        } else {
          byWhite.add(piece);
        }
      }
    });

    return {'w': byWhite, 'b': byBlack};
  }

  // ---------- What the user does ----------

  /// The user tapped a square.
  void tapSquare(String square) {
    if (isOver || locked) return;

    if (selected != null && targets.contains(square)) {
      _playHuman(selected!, square);
    } else {
      select(square);
    }
  }

  /// Pick the piece on [square] and work out where it can go.
  void select(String square) {
    selected = null;
    targets = [];

    if (!isOver && !locked && _isMine(turn)) {
      final moves = _legalMovesFrom(square);

      if (moves.isNotEmpty) {
        selected = square;
        targets = {for (final m in moves) m['to'] as String}.toList();
      }
    }

    notifyListeners();
  }

  /// The user dragged a piece and dropped it on [to].
  void dropMove(String from, String to) {
    if (isOver || locked || !_isMine(turn)) return;

    final legal = _legalMovesFrom(from).any((m) => m['to'] == to);

    if (legal) {
      _playHuman(from, to);
    } else {
      selected = null;
      targets = [];
      notifyListeners();
    }
  }

  void flip() {
    flipped = !flipped;
    notifyListeners();
  }

  /// Pause (true) or resume (false) the game.
  void setLocked(bool value) {
    locked = value;
    selected = null;
    targets = [];
    notifyListeners();
  }

  void endWith(String text) {
    result = text;
    selected = null;
    targets = [];
    notifyListeners();
  }

  /// Start again (from [fen] if given, otherwise the same start position).
  void reset([String? fen]) {
    if (fen != null) _startFen = fen;

    _chess = _create(_startFen);
    sans.clear();
    selected = null;
    targets = [];
    lastFrom = null;
    lastTo = null;
    result = null;
    locked = false;

    notifyListeners();
  }

  /// Take back the last move (puzzles use this for wrong answers).
  void undo() {
    _chess.undo_move();

    if (sans.isNotEmpty) sans.removeLast();

    lastFrom = null;
    lastTo = null;
    selected = null;
    targets = [];
    result = null;

    notifyListeners();
  }

  /// Play a move written like "e2e4" without the user touching the board.
  void playUci(String uci) {
    if (_apply(uci.substring(0, 2), uci.substring(2, 4))) {
      _checkResult();
      notifyListeners();
    }
  }

  /// If it is the bot's turn right now, let it play.
  void kickBot() {
    if (botPlays && !isOver && !_isMine(turn)) {
      _scheduleBot();
    }
  }

  // ---------- Inside the class ----------

  List<Map> _legalMovesFrom(String square) {
    final list = _chess.moves({'square': square, 'verbose': true});

    return [for (final m in list) m as Map];
  }

  void _playHuman(String from, String to) {
    if (_apply(from, to)) {
      onHumanMove?.call('$from$to');
      _checkResult();
      notifyListeners();
      kickBot();
    }
  }

  /// Makes the move in the rules engine. Returns false if it was illegal.
  bool _apply(String from, String to) {
    String? san;

    for (final m in _legalMovesFrom(from)) {
      if (m['to'] == to) {
        san = m['san'] as String?;
        break;
      }
    }

    final ok = _chess.move({'from': from, 'to': to, 'promotion': 'q'});

    if (ok != true) return false;

    sans.add(san ?? '$from$to');
    lastFrom = from;
    lastTo = to;
    selected = null;
    targets = [];

    return true;
  }

  void _checkResult() {
    if (_chess.in_checkmate) {
      // The side to move is the one that got mated.
      result = turn == 'w'
          ? 'Checkmate. Black wins.'
          : 'Checkmate. White wins.';
    } else if (_chess.in_stalemate) {
      result = 'Draw by stalemate.';
    } else if (_chess.game_over) {
      result = 'Draw.';
    }
  }

  /// Fake bot: waits a moment, then plays a random legal move.
  void _scheduleBot() {
    if (_botThinking) return;

    _botThinking = true;

    Future.delayed(const Duration(milliseconds: 700), () {
      _botThinking = false;

      // Stay still while paused; resume() below kicks the bot again.
      if (_disposed || isOver || locked || _isMine(turn)) return;

      final list = _chess.moves({'verbose': true});

      if (list.isEmpty) return;

      final move = list[_random.nextInt(list.length)] as Map;

      if (_apply(move['from'] as String, move['to'] as String)) {
        _checkResult();
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}