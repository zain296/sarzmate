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
    this.practice = false, // true: one person moves both sides
    this.vsBot = false, // true: the other side is the (fake) bot
    this.youSide = 'w',
    this.minutes = 5,
    this.increment = 0,
    this.startFen,
  });

  final String label; // small text above the title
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
  late final GameClock clock;
  bool _sheetShown = false;

  @override
  void initState() {
    super.initState();
    final c = widget.config;
    game = ChessGame(
      fen: c.startFen,
      humanSide: c.practice ? null : c.youSide,
      botPlays: c.vsBot,
    );
    // If you play black, show the board from black's side.
    game.flipped = !c.practice && c.youSide == 'b';
    clock = GameClock(
      minutes: c.minutes,
      incrementSeconds: c.increment,
      onFlag: (side) => game.endWith(
          side == 'w' ? 'Time is up. Black wins.' : 'Time is up. White wins.'),
    );
    game.addListener(_onGameChanged);
    clock.start(game.turn);
    game.kickBot(); // if the bot plays white, it moves first
  }

  @override
  void dispose() {
    game.removeListener(_onGameChanged);
    game.dispose();
    clock.dispose();
    super.dispose();
  }

  /// Runs every time the game changes (a move, a selection, a result).
  void _onGameChanged() {
    if (game.isOver) {
      clock.pause();
      if (!_sheetShown) {
        _sheetShown = true;
        // Wait until the current frame is finished before opening a sheet.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showResultSheet();
        });
      }
      return;
    }
    // After a move the other side's clock must start.
    if (clock.running != game.turn) clock.switchTo(game.turn);
  }

  void _rematch() {
    _sheetShown = false;
    clock.reset();
    game.reset(); // the listener restarts the clock
    game.kickBot();
  }

  void _resign() {
    final c = widget.config;
    final loser = c.practice ? game.turn : c.youSide;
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
    if (widget.config.practice) {
      game.endWith('Draw agreed.');
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Draw offer sent (demo).')));
    }
  }

  void _showResultSheet() {
    final text = Theme.of(context).textTheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.gameCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Game over',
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
                    onPressed: () => Navigator.pop(sheetContext),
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

    return Scaffold(
      backgroundColor: AppColors.gamePanel,
      body: SafeArea(
        // Rebuild the layout whenever the game changes (turn, flip, result).
        child: ListenableBuilder(
          listenable: game,
          builder: (context, _) {
            final topSide = game.flipped ? 'w' : 'b';
            final bottomSide = game.flipped ? 'b' : 'w';

            return LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth >= 700 && c.maxWidth > c.maxHeight;

              // Wide screen: board on the left, everything else on the right.
              if (wide) {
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
            });
          },
        ),
      ),
    );
  }

  Widget _header(TextTheme text) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          style: IconButton.styleFrom(
              side: const BorderSide(color: Colors.white24)),
        ),
        Expanded(
          child: Column(
            children: [
              Text(widget.config.label,
                  style: text.labelSmall?.copyWith(color: Colors.white60)),
              Text(widget.config.title,
                  style: text.titleLarge?.copyWith(color: Colors.white)),
            ],
          ),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz, color: Colors.white),
          onSelected: (value) {
            if (value == 'flip') game.flip();
            if (value == 'restart') _rematch();
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'flip', child: Text('Flip board')),
            PopupMenuItem(value: 'restart', child: Text('Restart game')),
          ],
        ),
      ],
    );
  }

  /// One player row: badge, name, small line, and the clock.
  Widget _seat(String side, TextTheme text) {
    final c = widget.config;
    final isWhite = side == 'w';
    final name = isWhite ? c.whiteName : c.blackName;
    var sub = isWhite ? c.whiteSub : c.blackSub;
    if (c.youSide == side && game.turn == side && !game.isOver) {
      sub = '$sub · Your turn';
    }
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
        _ClockPill(
          ms: isWhite ? clock.whiteMs : clock.blackMs,
          active: game.turn == side && !game.isOver,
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
      // White's move gets a number: "1. e4", black's does not: "e5".
      parts.add(i.isEven ? '${i ~/ 2 + 1}. ${game.sans[i]}' : game.sans[i]);
    }
    final start = parts.length > 8 ? parts.length - 8 : 0;
    return (start > 0 ? '… ' : '') + parts.sublist(start).join('  ');
  }

  /// Status card, captured pieces, move list and the three buttons.
  List<Widget> _info(TextTheme text) {
    final c = widget.config;
    final turnName = game.turn == 'w' ? 'White' : 'Black';
    final cap = game.captured;
    final all = [...cap['w']!, ...cap['b']!];
    final diff = _value(cap['w']!) - _value(cap['b']!);

    String subLine;
    if (game.isOver) {
      subLine = game.result!;
    } else if (c.practice) {
      subLine = 'Practice freely with both sides';
    } else {
      subLine = game.turn == c.youSide ? 'Your move' : 'Opponent is thinking…';
    }

    return [
      // Status card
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
                  Text(
                    game.isOver
                        ? 'Game over'
                        : '$turnName to move${game.inCheck ? ' · Check' : ''}',
                    style: text.titleMedium?.copyWith(color: Colors.white),
                  ),
                  Text(subLine,
                      style: text.bodySmall?.copyWith(color: Colors.white60)),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),

      // Captured pieces
      Row(
        children: [
          Text('Captured',
              style: text.bodySmall?.copyWith(color: Colors.white60)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              all.map(pieceGlyph).join(' '),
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

      // Move list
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
      const SizedBox(height: 12),

      // Buttons
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24)),
              onPressed: game.isOver ? null : _confirmResign,
              child: const Text('Resign'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24)),
              onPressed: game.isOver ? null : _offerDraw,
              child: const Text('Offer draw'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.clockWhiteSide,
                  foregroundColor: AppColors.lightText),
              onPressed: game.flip,
              child: const Text('Flip board'),
            ),
          ),
        ],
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