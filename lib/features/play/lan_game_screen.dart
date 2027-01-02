import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/board_size.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_sound.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/data/models/match_record.dart';
import 'package:sarzmate/features/game/board_view.dart';
import 'package:sarzmate/features/game/piece_image.dart';

/// Real peer-to-peer LAN game screen communicating over a live TCP [Socket].
class LanGameScreen extends StatefulWidget {
  const LanGameScreen({
    super.key,
    required this.socket,
    required this.mySide,
    required this.myName,
    required this.opponentName,
    required this.minutes,
  });

  final Socket socket;
  final String mySide; // 'w' or 'b'
  final String myName;
  final String opponentName;
  final int minutes;

  @override
  State<LanGameScreen> createState() => _LanGameScreenState();
}

class _LanGameScreenState extends State<LanGameScreen> {
  late final ChessGame game;
  late final GameClock _clock;
  StreamSubscription<List<int>>? _sub;
  final StringBuffer _buffer = StringBuffer();
  bool _dialogShown = false;
  bool _leaving = false;
  String? _status;

  bool get _isWhite => widget.mySide == 'w';
  bool get _isMyTurn => !game.isOver && game.turn == widget.mySide;

  @override
  void initState() {
    super.initState();
    game = ChessGame(humanSide: widget.mySide);
    game.flipped = !_isWhite;
    game.onHumanMove = _onLocalMove;
    game.onPickPromotion = _showPromotionDialog;

    _clock = GameClock(
      minutes: widget.minutes,
      onFlag: _onFlag,
    );
    _clock.start('w');

    _sub = widget.socket.listen(
      _onData,
      onError: (_) => _onDisconnected(),
      onDone: _onDisconnected,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    widget.socket.destroy();
    game.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _send(Map<String, dynamic> msg) {
    try {
      widget.socket.write('${jsonEncode(msg)}\n');
    } catch (_) {}
  }

  void _onData(List<int> bytes) {
    _buffer.write(utf8.decode(bytes, allowMalformed: true));
    while (true) {
      final text = _buffer.toString();
      final nl = text.indexOf('\n');
      if (nl == -1) break;
      final line = text.substring(0, nl).trim();
      _buffer.clear();
      _buffer.write(text.substring(nl + 1));
      if (line.isEmpty) continue;
      try {
        _handleMessage(jsonDecode(line) as Map<String, dynamic>);
      } catch (_) {}
    }
  }

  void _handleMessage(Map<String, dynamic> msg) {
    final type = msg['type'];
    if (type == 'move') {
      final moves = (msg['moves'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];
      if (moves.length > game.sans.length) {
        game.restoreMoves(moves);
        final last = game.sans.last;
        last.contains('x') ? AppSound.capture() : AppSound.move();
        if (game.isOver) {
          _finishLocal(game.result ?? 'Game over.');
        } else {
          _clock.start(game.turn);
        }
        if (mounted) setState(() {});
      }
    } else if (type == 'resign') {
      final reason =
          '${widget.opponentName} resigned. You win!';
      _finishLocal(reason, forcedResult: MatchResult.won);
    }
  }

  void _onDisconnected() {
    if (!mounted || game.isOver || _dialogShown) return;
    _clock.pause();
    setState(() => _status = 'Opponent disconnected');
    _finishLocal(
      '${widget.opponentName} disconnected.',
      forcedResult: MatchResult.won,
    );
  }

  void _onLocalMove(String uci) {
    if (game.sans.isEmpty) return;
    final last = game.sans.last;
    last.contains('x') ? AppSound.capture() : AppSound.move();
    _send({'type': 'move', 'moves': game.sans});
    if (game.isOver) {
      _finishLocal(game.result ?? 'Game over.');
    } else {
      _clock.start(game.turn);
    }
    if (mounted) setState(() {});
  }

  void _onFlag(String flaggedSide) {
    if (game.isOver) return;
    final reason = game.timeoutResult(flaggedSide);
    _finishLocal(reason);
  }

  Future<void> _resign() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resign this LAN game?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Resign'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    _send({'type': 'resign'});
    _finishLocal('You resigned.', forcedResult: MatchResult.lost);
  }

  void _finishLocal(String reason, {MatchResult? forcedResult}) {
    if (_dialogShown || !mounted) return;
    _dialogShown = true;
    _clock.pause();
    if (!game.isOver) game.endWith(reason);
    AppSound.end();

    final lower = reason.toLowerCase();
    final result = forcedResult ??
        (lower.contains('white wins')
            ? (_isWhite ? MatchResult.won : MatchResult.lost)
            : lower.contains('black wins')
                ? (_isWhite ? MatchResult.lost : MatchResult.won)
                : MatchResult.draw);

    MatchHistoryStore.add(MatchRecord(
      opponent: widget.opponentName,
      mode: 'LAN',
      timeLabel: '${widget.minutes} min',
      result: result,
      ratingChange: 0,
      playedAt: DateTime.now(),
      moves: List<String>.from(game.sans),
    ));

    final (IconData icon, Color accent, String title) = switch (result) {
      MatchResult.won => (
          Icons.emoji_events_outlined,
          AppColors.darkPrimary,
          'Victory!'
        ),
      MatchResult.draw => (
          Icons.handshake_outlined,
          AppColors.amber,
          "It's a Draw"
        ),
      MatchResult.lost => (
          Icons.flag_outlined,
          const Color(0xFFFF8E86),
          'Defeat'
        ),
    };

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.gameCard,
        title: Row(
          children: [
            Icon(icon, color: accent),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(reason, style: const TextStyle(color: Colors.white70)),
        actions: [
          FilledButton(
            onPressed: () {
              if (_leaving) return;
              _leaving = true;
              Navigator.pop(ctx);
              if (mounted) {
                Navigator.of(context).popUntil((r) => r.isFirst);
              }
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<String?> _showPromotionDialog(String side) async {
    if (!mounted) return 'q';
    final isWhite = side == 'w';
    const pieces = [
      ('q', 'Queen'),
      ('r', 'Rook'),
      ('b', 'Bishop'),
      ('n', 'Knight'),
    ];
    return showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.gameCard,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final (code, _) in pieces)
                InkWell(
                  onTap: () => Navigator.pop(ctx, code),
                  child: pieceImage(isWhite ? code.toUpperCase() : code, 42),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final topSide = game.flipped ? 'w' : 'b';
        final bottomSide = game.flipped ? 'b' : 'w';
        return Scaffold(
          backgroundColor: AppColors.gamePanel,
          body: SafeArea(
            child: Column(
              children: [
                SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () =>
                            Navigator.of(context).popUntil((r) => r.isFirst),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('LAN GAME',
                                style: text.labelSmall
                                    ?.copyWith(color: Colors.white60)),
                            Text(
                              _status ??
                                  (_isMyTurn ? 'Your turn' : "Opponent's turn"),
                              style: text.titleMedium
                                  ?.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: game.flip,
                        icon: const Icon(Icons.swap_vert, color: Colors.white),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_horiz, color: Colors.white),
                        onSelected: (v) {
                          if (v == 'resign') _resign();
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'resign',
                            enabled: !game.isOver,
                            child: const Text('Resign'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(builder: (context, c) {
                    const seatHeight = 56.0;
                    final side = boardSideFor(
                      maxWidth: c.maxWidth,
                      maxHeight: c.maxHeight,
                      reservedHeight: seatHeight * 2,
                      maxSide: 640,
                    );
                    final fullWidth = side >= c.maxWidth - 1;
                    return Center(
                      child: SizedBox(
                        width: side,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                                height: seatHeight, child: _seat(topSide, text)),
                            SizedBox(
                              width: side,
                              height: side,
                              child:
                                  BoardView(game: game, radius: fullWidth ? 0 : 6),
                            ),
                            SizedBox(
                                height: seatHeight,
                                child: _seat(bottomSide, text)),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _seat(String side, TextTheme text) {
    final isMine = side == widget.mySide;
    final name = isMine ? widget.myName : widget.opponentName;
    final active = !game.isOver && game.turn == side;
    final ms = side == 'w' ? _clock.whiteMs : _clock.blackMs;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          InitialsBadge(name,
              size: 40, background: AppColors.gameCard, foreground: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                Text(isMine ? 'You' : 'Same Wi-Fi',
                    style: text.bodySmall?.copyWith(color: Colors.white60)),
              ],
            ),
          ),
          ValueListenableBuilder<int>(
            valueListenable: ms,
            builder: (_, val, _) {
              final low = active && val <= 10000;
              final bg = low
                  ? AppColors.lossRed
                  : active
                      ? AppColors.clockWhiteSide
                      : AppColors.gameCardDark;
              final fg = (low || !active) ? Colors.white : AppColors.lightText;
              return Container(
                constraints: const BoxConstraints(minWidth: 86),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                    color: bg, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  formatClock(val),
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
