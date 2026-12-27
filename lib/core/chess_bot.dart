import 'dart:math';
import 'package:chess/chess.dart' as ch;
import 'package:flutter/foundation.dart';

/// Difficulty levels 0..4 matching AiSetupScreen:
/// 0 = Beginner, 1 = Casual, 2 = Intermediate, 3 = Advanced, 4 = Master.
class ChessBot {
  ChessBot._();

  static const int maxLevel = 4;

  /// Picks a move in a background isolate on native platforms (and fast
  /// time-capped execution on web so the UI never stalls).
  static Future<BotMove?> pickMove(String fen, int level) {
    final clamped = level.clamp(0, maxLevel);
    if (kIsWeb) {
      // On web, compute() runs on the main JS thread anyway; call directly
      // after the caller has yielded a frame, with a strict time cap.
      return Future.value(_searchIsolate(_SearchRequest(fen, clamped)));
    }
    return compute(_searchIsolate, _SearchRequest(fen, clamped));
  }

  /// Synchronous entry point (useful for unit tests).
  static BotMove? pickMoveSync(String fen, int level) {
    final clamped = level.clamp(0, maxLevel);
    return _searchIsolate(_SearchRequest(fen, clamped));
  }
}

class BotMove {
  const BotMove(this.from, this.to, {this.promotion = 'q'});

  final String from;
  final String to;
  final String promotion;
}

class _SearchRequest {
  const _SearchRequest(this.fen, this.level);
  final String fen;
  final int level;
}

const int _mateScore = 100000;

int _pieceValue(ch.PieceType type) => switch (type) {
      ch.PieceType.PAWN => 100,
      ch.PieceType.KNIGHT => 320,
      ch.PieceType.BISHOP => 330,
      ch.PieceType.ROOK => 500,
      ch.PieceType.QUEEN => 900,
      ch.PieceType.KING => 20000,
      _ => 0,
    };

// Piece-square tables from White's perspective (rank 8 at index 0..7, rank 1 at 56..63).
const List<int> _pawnTable = [
  0,  0,  0,  0,  0,  0,  0,  0,
  50, 50, 50, 50, 50, 50, 50, 50,
  10, 10, 20, 30, 30, 20, 10, 10,
  5,  5, 10, 25, 25, 10,  5,  5,
  0,  0,  0, 20, 20,  0,  0,  0,
  5, -5,-10,  0,  0,-10, -5,  5,
  5, 10, 10,-20,-20, 10, 10,  5,
  0,  0,  0,  0,  0,  0,  0,  0,
];

const List<int> _knightTable = [
  -50,-40,-30,-30,-30,-30,-40,-50,
  -40,-20,  0,  0,  0,  0,-20,-40,
  -30,  0, 10, 15, 15, 10,  0,-30,
  -30,  5, 15, 20, 20, 15,  5,-30,
  -30,  0, 15, 20, 20, 15,  0,-30,
  -30,  5, 10, 15, 15, 10,  5,-30,
  -40,-20,  0,  5,  5,  0,-20,-40,
  -50,-40,-30,-30,-30,-30,-40,-50,
];

const List<int> _bishopTable = [
  -20,-10,-10,-10,-10,-10,-10,-20,
  -10,  0,  0,  0,  0,  0,  0,-10,
  -10,  0,  5, 10, 10,  5,  0,-10,
  -10,  5,  5, 10, 10,  5,  5,-10,
  -10,  0, 10, 10, 10, 10,  0,-10,
  -10, 10, 10, 10, 10, 10, 10,-10,
  -10,  5,  0,  0,  0,  0,  5,-10,
  -20,-10,-10,-10,-10,-10,-10,-20,
];

const List<int> _rookTable = [
  0,  0,  0,  0,  0,  0,  0,  0,
  5, 10, 10, 10, 10, 10, 10,  5,
  -5,  0,  0,  0,  0,  0,  0, -5,
  -5,  0,  0,  0,  0,  0,  0, -5,
  -5,  0,  0,  0,  0,  0,  0, -5,
  -5,  0,  0,  0,  0,  0,  0, -5,
  -5,  0,  0,  0,  0,  0,  0, -5,
  0,  0,  0,  5,  5,  0,  0,  0,
];

const List<int> _queenTable = [
  -20,-10,-10, -5, -5,-10,-10,-20,
  -10,  0,  0,  0,  0,  0,  0,-10,
  -10,  0,  5,  5,  5,  5,  0,-10,
  -5,  0,  5,  5,  5,  5,  0, -5,
  0,  0,  5,  5,  5,  5,  0, -5,
  -10,  5,  5,  5,  5,  5,  0,-10,
  -10,  0,  5,  0,  0,  0,  0,-10,
  -20,-10,-10, -5, -5,-10,-10,-20,
];

const List<int> _kingMidTable = [
  -30,-40,-40,-50,-50,-40,-40,-30,
  -30,-40,-40,-50,-50,-40,-40,-30,
  -30,-40,-40,-50,-50,-40,-40,-30,
  -30,-40,-40,-50,-50,-40,-40,-30,
  -20,-30,-30,-40,-40,-30,-30,-20,
  -10,-20,-20,-20,-20,-20,-20,-10,
  20, 20,  0,  0,  0,  0, 20, 20,
  20, 30, 10,  0,  0, 10, 30, 20,
];

class _SearchContext {
  _SearchContext(this.maxMs) : watch = Stopwatch()..start();

  final int maxMs;
  final Stopwatch watch;
  int nodes = 0;
  bool timedOut = false;

  bool shouldStop() {
    if (timedOut) return true;
    // Check elapsed time periodically to avoid Stopwatch overhead on every node.
    if ((++nodes & 63) == 0 && watch.elapsedMilliseconds >= maxMs) {
      timedOut = true;
      return true;
    }
    return false;
  }
}

BotMove? _searchIsolate(_SearchRequest req) {
  final board = ch.Chess.fromFEN(req.fen);
  final moves = board.generate_moves();
  if (moves.isEmpty) return null;

  final rng = Random();

  // Level 0 (Beginner): fast, mostly random, occasionally grabs captures/mates.
  if (req.level == 0 && rng.nextDouble() < 0.70) {
    return _toBotMove(moves[rng.nextInt(moves.length)]);
  }

  final maxDepth = switch (req.level) {
    0 => 1,
    1 => 1,
    2 => 2,
    3 => 3,
    _ => 3,
  };

  final maxMs = switch (req.level) {
    0 => 10,
    1 => 20,
    2 => 45,
    3 => 75,
    _ => 110,
  };

  final noise = switch (req.level) {
    0 => 180,
    1 => 65,
    2 => 18,
    3 => 4,
    _ => 0,
  };

  final useQuiescence = req.level >= 4;
  _orderMoves(moves);

  final maximizing = board.turn == ch.Color.WHITE;
  ch.Move bestMove = moves.first;
  final ctx = _SearchContext(maxMs);

  // Iterative deepening: depth 1 is always completed quickly, deeper depths
  // refine the choice within the strict time budget.
  for (var depth = 1; depth <= maxDepth; depth++) {
    ch.Move depthBest = bestMove;
    int bestScore = maximizing ? -_mateScore * 2 : _mateScore * 2;
    var completedDepth = true;

    for (final move in moves) {
      if (ctx.shouldStop() && depth > 1) {
        completedDepth = false;
        break;
      }

      board.make_move(move);
      var score = _alphabeta(
        board,
        depth - 1,
        -_mateScore * 2,
        _mateScore * 2,
        !maximizing,
        useQuiescence,
        ctx,
      );
      board.undo_move();

      if (ctx.timedOut && depth > 1) {
        completedDepth = false;
        break;
      }

      if (noise > 0 && depth == maxDepth) {
        score += rng.nextInt(noise * 2 + 1) - noise;
      }

      if (maximizing) {
        if (score > bestScore) {
          bestScore = score;
          depthBest = move;
        }
      } else {
        if (score < bestScore) {
          bestScore = score;
          depthBest = move;
        }
      }
    }

    if (completedDepth) {
      bestMove = depthBest;
      // Put best move first for next iteration's move ordering.
      moves.remove(bestMove);
      moves.insert(0, bestMove);
      // Stop early if forced mate is already found.
      if (bestScore.abs() >= _mateScore - 10) break;
    } else {
      break;
    }
  }

  return _toBotMove(bestMove);
}

BotMove _toBotMove(ch.Move m) {
  final promo = m.promotion != null ? m.promotion!.name.toLowerCase() : 'q';
  return BotMove(m.fromAlgebraic, m.toAlgebraic, promotion: promo);
}

int _alphabeta(
  ch.Chess board,
  int depth,
  int alpha,
  int beta,
  bool maximizing,
  bool useQuiescence,
  _SearchContext ctx,
) {
  if (ctx.shouldStop()) return _evaluate(board);

  if (depth <= 0) {
    if (useQuiescence) {
      return _quiescence(board, alpha, beta, maximizing, 1, ctx);
    }
    return _evaluate(board);
  }

  final moves = board.generate_moves();
  if (moves.isEmpty) {
    if (board.in_check) {
      return maximizing ? -(_mateScore + depth) : (_mateScore + depth);
    }
    return 0;
  }

  _orderMoves(moves);

  if (maximizing) {
    var value = -_mateScore * 2;
    for (final move in moves) {
      board.make_move(move);
      final score = _alphabeta(
          board, depth - 1, alpha, beta, false, useQuiescence, ctx);
      board.undo_move();
      if (score > value) value = score;
      if (value > alpha) alpha = value;
      if (alpha >= beta || ctx.timedOut) break;
    }
    return value;
  } else {
    var value = _mateScore * 2;
    for (final move in moves) {
      board.make_move(move);
      final score =
          _alphabeta(board, depth - 1, alpha, beta, true, useQuiescence, ctx);
      board.undo_move();
      if (score < value) value = score;
      if (value < beta) beta = value;
      if (alpha >= beta || ctx.timedOut) break;
    }
    return value;
  }
}

int _quiescence(
  ch.Chess board,
  int alpha,
  int beta,
  bool maximizing,
  int qDepth,
  _SearchContext ctx,
) {
  final standPat = _evaluate(board);
  if (qDepth <= 0 || ctx.shouldStop()) return standPat;

  final captures =
      board.generate_moves().where((m) => m.captured != null).toList();
  if (captures.isEmpty) return standPat;
  _orderMoves(captures);

  if (maximizing) {
    if (standPat >= beta) return beta;
    if (alpha < standPat) alpha = standPat;

    for (final move in captures) {
      board.make_move(move);
      final score = _quiescence(board, alpha, beta, false, qDepth - 1, ctx);
      board.undo_move();
      if (score >= beta) return beta;
      if (score > alpha) alpha = score;
      if (ctx.timedOut) break;
    }
    return alpha;
  } else {
    if (standPat <= alpha) return alpha;
    if (beta > standPat) beta = standPat;

    for (final move in captures) {
      board.make_move(move);
      final score = _quiescence(board, alpha, beta, true, qDepth - 1, ctx);
      board.undo_move();
      if (score <= alpha) return alpha;
      if (score < beta) beta = score;
      if (ctx.timedOut) break;
    }
    return beta;
  }
}

void _orderMoves(List<ch.Move> moves) {
  moves.sort((a, b) => _moveScore(b).compareTo(_moveScore(a)));
}

int _moveScore(ch.Move m) {
  var score = 0;
  if (m.captured != null) {
    final victim = _pieceValue(m.captured!);
    final attacker = _pieceValue(m.piece);
    score += 10 * victim - attacker;
  }
  if (m.promotion != null) {
    score += _pieceValue(m.promotion!);
  }
  return score;
}

/// Static evaluation in centipawns (+ = White advantage, - = Black advantage).
int _evaluate(ch.Chess board) {
  var score = 0;

  // Iterate over 0x88 board squares (0..127, valid squares have (i & 0x88) == 0).
  for (var i = 0; i < 128; i++) {
    if ((i & 0x88) != 0) {
      i += 7;
      continue;
    }
    final piece = board.board[i];
    if (piece == null) continue;

    final rank = i >> 4; // 0 = rank 8, 7 = rank 1
    final file = i & 7;
    final whiteIdx = rank * 8 + file;
    final blackIdx = (7 - rank) * 8 + file;
    final idx = piece.color == ch.Color.WHITE ? whiteIdx : blackIdx;

    final material = _pieceValue(piece.type);
    final positional = switch (piece.type) {
      ch.PieceType.PAWN => _pawnTable[idx],
      ch.PieceType.KNIGHT => _knightTable[idx],
      ch.PieceType.BISHOP => _bishopTable[idx],
      ch.PieceType.ROOK => _rookTable[idx],
      ch.PieceType.QUEEN => _queenTable[idx],
      ch.PieceType.KING => _kingMidTable[idx],
      _ => 0,
    };

    final total = material + positional;
    if (piece.color == ch.Color.WHITE) {
      score += total;
    } else {
      score -= total;
    }
  }

  return score;
}
