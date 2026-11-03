import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/features/game/board_view.dart';

/// Everything that differs between game types.
class GameConfig {
  const GameConfig({
    required this.label,
    required this.title,
    required this.whiteName,
    required this.whiteSub,
    required this.blackName,
    required this.blackSub,
    this.practice = false, // one person moves both sides
    this.vsBot = false, // the other side is the (fake) opponent
    this.youSide = 'w',
    this.minutes = 0, // 0 = no clock
    this.increment = 0,
    this.startFen,
  });

  final String label;
  final String title;
  final String whiteName;
  final String whiteSub;
  final String blackName;
  final String blackSub;
  final bool practice;
  final bool vsBot;
  final String youSide;
  final int minutes;
  final int increment;
  final String? startFen;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.config});
  final GameConfig config;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final ChessGame game;
  GameClock? _clock; // null when the game has no clock
  Timer? _abortTimer;
  // Seconds left to make the first move, or null when no countdown runs.
  final ValueNotifier<int?> _abort = ValueNotifier(null);
  bool _sheetShown = false;
  bool _paused = false;
  bool _aborted = false;
  int _timerPly = -1; // the move count we last started the abort timer for

  GameConfig get cfg => widget.config;

  /// A game that starts from the normal start position (not a resumed one).
  bool get _fresh => cfg.startFen == null;

  @override
  void initState() {
    super.initState();
    game = ChessGame(
      fen: cfg.startFen,
      humanSide: cfg.practice ? null : cfg.youSide,
      botPlays: cfg.vsBot,
    );
    // If you play black, show the board from black's side.
    game.flipped = !cfg.practice && cfg.youSide == 'b';

    if (cfg.minutes > 0) {
      _clock = GameClock(
        minutes: cfg.minutes,
        incrementSeconds: cfg.increment,
        onFlag: (side) => game.endWith(
            side == 'w' ? 'Time is up. Black wins.' : 'Time is up. White wins.'),
      );
    }
    game.addListener(_onGameChanged);
    _onGameChanged(); // starts the first-move countdown
    game.kickBot(); // if the bot plays white, it moves first
  }

  @override
  void dispose() {
    _abortTimer?.cancel();
    _abort.dispose();
    game.removeListener(_onGameChanged);
    game.dispose();
    _clock?.dispose();
    super.dispose();
  }

  // ---------- Reacting to the game ----------

  void _onGameChanged() {
    if (game.isOver) {
      _clock?.pause();
      _abortTimer?.cancel();
      _abort.value = null;
      if (!_sheetShown) {
        _sheetShown = true;
        // Wait until this frame is finished before opening a sheet.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showResultSheet();
        });
      }
      return;
    }

    // Restart the first-move countdown whenever the move count changes.
    if (game.sans.length != _timerPly) {
      _timerPly = game.sans.length;
      _updateAbortTimer();
    }

    // The clock starts only after both players have moved once.
    final clock = _clock;
    final started = game.sans.length >= 2 || !_fresh;
    if (clock != null && !_paused && started && clock.running != game.turn) {
      clock.switchTo(game.turn);
    }
  }

  /// 10 seconds for each player's FIRST move. If missed, abort (no result).
  void _updateAbortTimer() {
    _abortTimer?.cancel();
    _abort.value = null;
    if (cfg.practice || !_fresh || game.isOver || game.sans.length >= 2) return;
    // The fake bot moves by itself, so only count down on your own turn.
    if (cfg.vsBot && game.turn != cfg.youSide) return;

    _abort.value = 10;
    _abortTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = (_abort.value ?? 1) - 1;
      if (left <= 0) {
        t.cancel();
        _abort.value = null;
        _aborted = true;
        game.endWith('No move was made, so the game was aborted. The result is not counted.');
      } else {
        _abort.value = left;
      }
    });
  }

  // ---------- Buttons and menu ----------

  void _leave() {
    if (!mounted) return;
    // The first screen in the stack is the main app, so this goes home.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// Back arrow or Android back button during a live game.
  Future<void> _onBack() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Leave this game?'),
        content: const Text('The game will be closed and you will lose it.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Leave')),
        ],
      ),
    );
    if (leave != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    _sheetShown = true; // we leave right away, so no result sheet
    if (game.sans.length < 2) {
      game.endWith('Aborted.');
      messenger.showSnackBar(const SnackBar(
          content: Text('Game aborted. The result is not counted.')));
    } else {
      _resign();
      messenger.showSnackBar(
          const SnackBar(content: Text('You left the game. It counts as a loss.')));
    }
    _leave();
  }

  void _resign() {
    final loser = cfg.practice ? game.turn : cfg.youSide;
    game.endWith(loser == 'w'
        ? 'White resigned. Black wins.'
        : 'Black resigned. White wins.');
  }

  Future<void> _confirmResign() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Resign this game?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Resign')),
        ],
      ),
    );
    if (ok == true) _resign();
  }

  void _offerDraw() {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draw offer sent. Opponent declined (demo).')));
  }

  void _togglePause() {
    if (game.isOver) return;
    setState(() => _paused = !_paused);
    game.setLocked(_paused);
    final clock = _clock;
    if (clock == null) return;
    if (_paused) {
      clock.pause();
    } else if (game.sans.length >= 2) {
      clock.start(game.turn);
    }
  }

  void _rematch() {
    _sheetShown = false;
    _aborted = false;
    _paused = false;
    _timerPly = -1;
    _clock?.reset();
    game.setLocked(false);
    game.reset(); // the listener restarts the countdown
    game.kickBot();
  }

  void _onMenu(String value) {
    switch (value) {
      case 'flip':
        game.flip();
      case 'pause':
        _togglePause();
      case 'restart':
        _rematch();
      case 'draw':
        _offerDraw();
      case 'resign':
        _confirmResign();
    }
  }

  void _showResultSheet() {
    final text = Theme.of(context).textTheme;
    showModalBottomSheet(
      context: context,
      isDismissible: false, // you must choose Close or Rematch
      enableDrag: false,
      backgroundColor: AppColors.gameCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_aborted ? 'Game aborted' : 'Game over',
                style: text.headlineMedium?.copyWith(color: Colors.white)),
            const SizedBox(height: 8),
            Text(game.result ?? '',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: Colors.white70)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24)),
                    onPressed: () {
                      Navigator.pop(sheetContext); // close the sheet
                      _leave(); // then go to the main screen
                    },
                    child: const Text('Close'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.clockWhiteSide,
                        foregroundColor: AppColors.lightText),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _rematch();
                    },
                    child: const Text('Rematch'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Building the screen ----------

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final topSide = game.flipped ? 'w' : 'b';
        final bottomSide = game.flipped ? 'b' : 'w';

        // PopScope catches the Android back button. While a real game is
        // running we block it and ask first.
        return PopScope(
          canPop: game.isOver || cfg.practice,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _onBack();
          },
          child: Scaffold(
            backgroundColor: AppColors.gamePanel,
            body: SafeArea(
              child: LayoutBuilder(builder: (context, c) {
                final wide = c.maxWidth >= 700 && c.maxWidth > c.maxHeight;

                if (wide) {
                  // Wide screen: board left, everything else right.
                  return Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Center(child: BoardView(game: game)),
                        ),
                      ),
                      SizedBox(
                        width: 380,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(0, 8, 14, 16),
                          child: Column(
                            children: [
                              _header(text),
                              const SizedBox(height: 12),
                              _seat(topSide, text),
                              const SizedBox(height: 8),
                              _seat(bottomSide, text),
                              const SizedBox(height: 12),
                              ..._info(text),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }

                // Phone: one scrolling column.
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        children: [
                          _header(text),
                          const SizedBox(height: 12),
                          _seat(topSide, text),
                          const SizedBox(height: 8),
                          BoardView(game: game),
                          const SizedBox(height: 8),
                          _seat(bottomSide, text),
                          const SizedBox(height: 12),
                          ..._info(text),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }

  Widget _header(TextTheme text) {
    return Row(
      children: [
        IconButton(
          // maxPop respects PopScope: it asks first during a live game.
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          style: IconButton.styleFrom(
              side: const BorderSide(color: Colors.white24)),
        ),
        Expanded(
          child: Column(
            children: [
              Text(cfg.label,
                  style: text.labelSmall?.copyWith(color: Colors.white60)),
              Text(cfg.title,
                  style: text.titleLarge?.copyWith(color: Colors.white)),
            ],
          ),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz, color: Colors.white),
          onSelected: _onMenu,
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'flip', child: Text('Flip board')),
            if (cfg.practice)
              PopupMenuItem(
                  value: 'pause',
                  enabled: !game.isOver,
                  child: Text(_paused ? 'Resume' : 'Pause')),
            if (cfg.practice)
              const PopupMenuItem(value: 'restart', child: Text('Restart game')),
            if (!cfg.practice)
              PopupMenuItem(
                  value: 'draw',
                  enabled: !game.isOver,
                  child: const Text('Offer draw')),
            if (!cfg.practice)
              PopupMenuItem(
                  value: 'resign',
                  enabled: !game.isOver,
                  child: const Text('Resign')),
          ],
        ),
      ],
    );
  }

  /// One player row: badge, name, small line, and the clock (if any).
  Widget _seat(String side, TextTheme text) {
    final isWhite = side == 'w';
    final name = isWhite ? cfg.whiteName : cfg.blackName;
    var sub = isWhite ? cfg.whiteSub : cfg.blackSub;
    if (!cfg.practice && cfg.youSide == side && game.turn == side && !game.isOver) {
      sub = '$sub · Your turn';
    }
    final clock = _clock;

    return Row(
      children: [
        InitialsBadge(name,
            size: 40,
            round: true,
            background: AppColors.gameCard,
            foreground: Colors.white),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: text.titleMedium?.copyWith(color: Colors.white)),
              Text(sub,
                  style: text.bodySmall?.copyWith(color: Colors.white60)),
            ],
          ),
        ),
        if (clock != null)
          _ClockPill(
            ms: isWhite ? clock.whiteMs : clock.blackMs,
            active: game.turn == side && !game.isOver && !_paused,
          ),
      ],
    );
  }

  int _value(List<String> pieces) {
    const values = {'p': 1, 'n': 3, 'b': 3, 'r': 5, 'q': 9};
    return pieces.fold(0, (sum, p) => sum + values[p.toLowerCase()]!);
  }

  String _recentMoves() {
    if (game.sans.isEmpty) return 'No moves yet';
    final parts = <String>[];
    for (var i = 0; i < game.sans.length; i++) {
      parts.add(i.isEven ? '${i ~/ 2 + 1}. ${game.sans[i]}' : game.sans[i]);
    }
    final start = parts.length > 8 ? parts.length - 8 : 0;
    return (start > 0 ? '… ' : '') + parts.sublist(start).join('  ');
  }

  /// Status card, captured pieces and the move list.
  List<Widget> _info(TextTheme text) {
    final turnName = game.turn == 'w' ? 'White' : 'Black';
    final cap = game.captured;
    final all = [...cap['w']!, ...cap['b']!];
    final diff = _value(cap['w']!) - _value(cap['b']!);

    String title;
    if (game.isOver) {
      title = 'Game over';
    } else if (_paused) {
      title = 'Paused';
    } else {
      title = '$turnName to move${game.inCheck ? ' · Check' : ''}';
    }

    String subLine;
    if (game.isOver) {
      subLine = game.result!;
    } else if (_paused) {
      subLine = 'Open the menu to resume';
    } else if (cfg.practice) {
      subLine = 'Practice freely with both sides';
    } else {
      subLine = game.turn == cfg.youSide ? 'Your move' : 'Opponent is thinking…';
    }

    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.gameCardDark,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                  color: AppColors.gameCard, shape: BoxShape.circle),
              child: const Icon(Icons.circle, size: 10, color: AppColors.success),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: text.titleMedium?.copyWith(color: Colors.white)),
                  // The first-move countdown shows here.
                  ValueListenableBuilder<int?>(
                    valueListenable: _abort,
                    builder: (context, left, _) => Text(
                      left == null
                          ? subLine
                          : 'Make your first move in ${left}s or the game is aborted',
                      style: text.bodySmall?.copyWith(
                          color: left == null ? Colors.white60 : AppColors.amber),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Text('Captured',
              style: text.bodySmall?.copyWith(color: Colors.white60)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              all.isEmpty ? '—' : all.map(pieceGlyph).join(' '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ),
          if (diff != 0)
            Text(diff > 0 ? '+$diff' : '$diff',
                style: text.labelMedium?.copyWith(color: AppColors.amber)),
        ],
      ),
      const SizedBox(height: 10),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.gameCardDark,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(_recentMoves(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(color: Colors.white70)),
      ),
    ];
  }
}

/// The clock next to a player. Only the digits rebuild on every tick.
class _ClockPill extends StatelessWidget {
  const _ClockPill({required this.ms, required this.active});
  final ValueNotifier<int> ms;
  final bool active; // true = it is this side's turn

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ValueListenableBuilder<int>(
      valueListenable: ms,
      builder: (context, value, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.clockWhiteSide : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: active ? null : Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!active) ...[
              const Icon(Icons.schedule, size: 14, color: Colors.white70),
              const SizedBox(width: 6),
            ],
            Text(
              formatClock(value),
              style: text.titleLarge?.copyWith(
                color: active ? AppColors.lightText : Colors.white,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}