import 'package:chess/chess.dart' show Chess, Color;
import 'package:flutter/foundation.dart';
import 'package:sarzmate/core/chess_bot.dart';

/// One chess game. Screens listen to it and redraw when it changes.
class ChessGame extends ChangeNotifier {
  ChessGame({
    String? fen,
    this.humanSide,
    this.botPlays = false,
    this.botLevel = 2,
  })  : _startFen = fen,
        _chess = _create(fen);

  static Chess _create(String? fen) =>
      fen == null ? Chess() : Chess.fromFEN(fen);

  Chess _chess;
  String? _startFen;

  /// Which side the person may move: 'w', 'b', or null for both (practice).
  String? humanSide;

  /// If true, the side the person does NOT control is played by the bot.
  final bool botPlays;

  /// Difficulty 0..4 (Beginner .. Master).
  final int botLevel;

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

  /// Optional UI hook asked when a human pawn reaches the promotion rank.
  /// Return 'q', 'r', 'b', or 'n'; returning null cancels the move.
  Future<String?> Function(String side)? onPickPromotion;

  bool _disposed = false;
  bool _botThinking = false;
  bool _pickingPromotion = false;
  String? _cachedFen;
  List<List<String>>? _cachedBoard;
  Map<String, List<String>>? _cachedCaptured;

  // ---------- Reading the position ----------

  String? get startFen => _startFen;

  String get fen => _chess.fen;

  String get turn => _chess.turn == Color.WHITE ? 'w' : 'b';

  bool get isOver => result != null;

  bool get inCheck => _chess.in_check;

  bool get inThreefoldRepetition => _chess.in_threefold_repetition;

  bool get inInsufficientMaterial => _chess.insufficient_material;

  /// The board as 8 rows (rank 8 first) of 8 strings.
  /// Uppercase = white piece, lowercase = black.
  List<List<String>> get board {
    final currentFen = fen;
    if (_cachedFen == currentFen && _cachedBoard != null) {
      return _cachedBoard!;
    }
    _cachedFen = currentFen;
    _cachedBoard = parseBoard(currentFen);
    _cachedCaptured = null;
    return _cachedBoard!;
  }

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
    final grid = board; // refreshes _cachedFen & clears _cachedCaptured if changed
    if (_cachedCaptured != null) return _cachedCaptured!;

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

    for (final row in grid) {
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

    _cachedCaptured = {'w': byWhite, 'b': byBlack};
    return _cachedCaptured!;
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
    if (selected == square) return;
    final hadSelection = selected != null || targets.isNotEmpty;
    selected = null;
    targets = [];

    if (!isOver && !locked && _isMine(turn)) {
      final moves = _legalMovesFrom(square);

      if (moves.isNotEmpty) {
        selected = square;
        targets = {for (final m in moves) m['to'] as String}.toList();
      }
    }

    if (hadSelection || selected != null) {
      notifyListeners();
    }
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

  /// Play a move written like "e2e4" or "e7e8n" without the user touching the board.
  void playUci(String uci) {
    final promo = uci.length > 4 ? uci.substring(4, 5) : 'q';
    if (_apply(uci.substring(0, 2), uci.substring(2, 4), promotion: promo)) {
      _checkResult();
      notifyListeners();
    }
  }

  /// Replays a list of SAN moves from the current start position to restore
  /// both the move list and threefold-repetition history.
  bool restoreMoves(List<String> moves, {String? fromFen}) {
    if (fromFen != null) _startFen = fromFen;
    final fresh = _create(_startFen);
    final replayed = <String>[];
    String? prevFrom;
    String? prevTo;

    for (final san in moves) {
      final res = fresh.move(san);
      if (res != true) return false;
      replayed.add(san);
    }

    // Determine last move highlights from verbose history if available.
    final hist = fresh.getHistory({'verbose': true});
    if (hist.isNotEmpty) {
      final last = hist.last;
      if (last is Map) {
        prevFrom = last['from'] as String?;
        prevTo = last['to'] as String?;
      }
    }

    _chess = fresh;
    sans
      ..clear()
      ..addAll(replayed);
    lastFrom = prevFrom;
    lastTo = prevTo;
    selected = null;
    targets = [];
    result = null;
    _checkResult();
    notifyListeners();
    return true;
  }

  /// Returns true if moving from [from] to [to] is a legal pawn promotion.
  bool isPromotionMove(String from, String to) {
    return _legalMovesFrom(from).any(
      (m) =>
          m['to'] == to &&
          (m['promotion'] != null ||
              (m['flags']?.toString().contains('p') ?? false)),
    );
  }

  /// Applies a human move with an explicit promotion piece ('q', 'r', 'b', 'n').
  void playHumanWithPromotion(String from, String to, String promotion) {
    if (isOver || locked || !_isMine(turn)) return;
    final promo = promotion.toLowerCase();
    if (_apply(from, to, promotion: promo)) {
      onHumanMove?.call('$from$to$promo');
      _checkResult();
      notifyListeners();
      kickBot();
    }
  }

  /// FIDE checkmate-material check for [side] ('w' or 'b'):
  /// Returns false if [side] has no possible way to checkmate (lone king,
  /// single bishop, single knight, or only bishops on same-colored squares).
  bool hasSufficientMatingMaterial(String side) {
    final isWhite = side == 'w';
    var knights = 0;
    var lightBishops = 0;
    var darkBishops = 0;

    final grid = board;
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final piece = grid[r][c];
        if (piece.isEmpty) continue;
        final pieceIsWhite = piece == piece.toUpperCase();
        if (pieceIsWhite != isWhite) continue;

        switch (piece.toLowerCase()) {
          case 'p':
          case 'r':
          case 'q':
            return true;
          case 'n':
            knights++;
          case 'b':
            if ((r + c).isEven) {
              lightBishops++;
            } else {
              darkBishops++;
            }
        }
      }
    }

    if (knights >= 2) return true;
    final totalBishops = lightBishops + darkBishops;
    if (knights >= 1 && totalBishops >= 1) return true;
    if (lightBishops >= 1 && darkBishops >= 1) return true;
    return false;
  }

  /// Computes the official FIDE timeout result when [flaggedSide] runs out of time.
  /// If the opponent cannot possibly checkmate, the game is a draw.
  String timeoutResult(String flaggedSide) {
    final opponent = flaggedSide == 'w' ? 'b' : 'w';
    if (!hasSufficientMatingMaterial(opponent)) {
      return 'Time is up. Draw by insufficient material.';
    }
    return flaggedSide == 'w'
        ? 'Time is up. Black wins.'
        : 'Time is up. White wins.';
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
    if (_pickingPromotion) return;
    if (isPromotionMove(from, to) && onPickPromotion != null) {
      final side = turn;
      _pickingPromotion = true;
      onPickPromotion!(side).then((choice) {
        _pickingPromotion = false;
        if (_disposed || isOver || locked || !_isMine(turn)) return;
        if (choice == null) {
          selected = null;
          targets = [];
          notifyListeners();
          return;
        }
        playHumanWithPromotion(from, to, choice);
      });
      return;
    }

    final wasPromotion = isPromotionMove(from, to);
    if (_apply(from, to)) {
      onHumanMove?.call(wasPromotion ? '$from${to}q' : '$from$to');
      _checkResult();
      notifyListeners();
      kickBot();
    }
  }

  /// Makes the move in the rules engine. Returns false if it was illegal.
  bool _apply(String from, String to, {String promotion = 'q'}) {
    String? san;

    for (final m in _legalMovesFrom(from)) {
      if (m['to'] == to) {
        san = m['san'] as String?;
        break;
      }
    }

    final ok = _chess.move({'from': from, 'to': to, 'promotion': promotion});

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
    } else if (_chess.in_threefold_repetition) {
      result = 'Draw by threefold repetition.';
    } else if (_chess.insufficient_material) {
      result = 'Draw by insufficient material.';
    } else if (_chess.in_draw) {
      result = 'Draw by 50-move rule.';
    } else if (_chess.game_over) {
      result = 'Draw.';
    }
  }

  /// Evaluates material balance from White's perspective (+ = White ahead).
  int materialBalance() {
    const values = {
      'P': 1,
      'N': 3,
      'B': 3,
      'R': 5,
      'Q': 9,
      'p': -1,
      'n': -3,
      'b': -3,
      'r': -5,
      'q': -9,
    };
    var total = 0;
    for (final row in board) {
      for (final piece in row) {
        if (piece.isNotEmpty) total += values[piece] ?? 0;
      }
    }
    return total;
  }

  /// Computes and plays a bot move at [botLevel] after yielding a frame so
  /// the human's move renders immediately with zero lag.
  Future<void> _scheduleBot() async {
    if (_botThinking) return;

    _botThinking = true;
    try {
      final startFen = fen;
      // Yield first so Flutter paints the human move immediately before thinking.
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (_disposed || isOver || locked || _isMine(turn) || fen != startFen) {
        return;
      }

      final move = await ChessBot.pickMove(startFen, botLevel);
      if (_disposed || isOver || locked || _isMine(turn) || fen != startFen) {
        return;
      }
      if (move == null) return;

      if (_apply(move.from, move.to, promotion: move.promotion)) {
        _checkResult();
        notifyListeners();
      }
    } finally {
      _botThinking = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}