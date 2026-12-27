import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/board_size.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_sound.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/match_record.dart';
import 'package:sarzmate/features/game/board_view.dart';
import 'package:sarzmate/features/game/piece_image.dart';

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
    this.vsBot = false, // the other side is played by the bot
    this.botLevel = 2,
    this.youSide = 'w',
    this.minutes = 0, // 0 = no clock
    this.increment = 0,
    this.startFen,
    this.savedMoves = const [],
    this.savedWhiteMs,
    this.savedBlackMs,
    this.onlineGameId,
    this.ratingChange,
  });

  final String label;
  final String title;
  final String whiteName;
  final String whiteSub;
  final String blackName;
  final String blackSub;
  final bool practice;
  final bool vsBot;
  final int botLevel;
  final String youSide;
  final int minutes;
  final int increment;
  final String? startFen;
  final List<String> savedMoves;
  final int? savedWhiteMs;
  final int? savedBlackMs;
  final String? onlineGameId;
  final int? ratingChange;
}

/// The normal chess start position (used by Rematch).
const _startPosition =
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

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
  bool _restarted = false; // true after a Rematch (it starts from move one)
  bool _leaving = false; // prevents double-popping when leaving
  int _timerPly = -1; // the move count we last started the abort timer for
  int _soundPly = 0; // the move count we last played a move sound for

  GameConfig get cfg => widget.config;

  /// A game that starts from the normal start position (not a resumed one).
  bool get _fresh => (cfg.startFen == null && cfg.savedMoves.isEmpty) || _restarted;

  @override
  void initState() {
    super.initState();
    final initialFen = cfg.savedMoves.isNotEmpty
        ? (cfg.startFen ?? _startPosition)
        : cfg.startFen;
    game = ChessGame(
      fen: initialFen,
      humanSide: cfg.practice ? null : cfg.youSide,
      botPlays: cfg.vsBot,
      botLevel: cfg.botLevel,
    );
    if (cfg.savedMoves.isNotEmpty) {
      game.restoreMoves(cfg.savedMoves, fromFen: initialFen);
    }
    game.onPickPromotion = _showPromotionDialog;
    // If you play black, show the board from black's side.
    game.flipped = !cfg.practice && cfg.youSide == 'b';

    if (cfg.minutes > 0) {
      _clock = GameClock(
        minutes: cfg.minutes,
        incrementSeconds: cfg.increment,
        initialWhiteMs: cfg.savedWhiteMs,
        initialBlackMs: cfg.savedBlackMs,
        onFlag: (side) => game.endWith(game.timeoutResult(side)),
      );
    }
    _soundPly = game.sans.length;
    game.addListener(_onGameChanged);
    _onGameChanged(); // starts the first-move countdown
    game.kickBot(); // if the bot plays white, it moves first
  }

  void _saveActiveGame() {
    if (game.isOver || cfg.practice || cfg.onlineGameId != null || game.sans.isEmpty) {
      return;
    }
    ActiveGameStore.save(SavedGame(
      label: cfg.label,
      title: cfg.title,
      whiteName: cfg.whiteName,
      whiteSub: cfg.whiteSub,
      blackName: cfg.blackName,
      blackSub: cfg.blackSub,
      fen: game.fen,
      youSide: cfg.youSide,
      vsBot: cfg.vsBot,
      botLevel: cfg.botLevel,
      minutes: cfg.minutes,
      increment: cfg.increment,
      moveCount: game.sans.length,
      startFen: game.startFen,
      moves: List<String>.from(game.sans),
      whiteMs: _clock?.whiteMs.value,
      blackMs: _clock?.blackMs.value,
    ));
  }

  @override
  void dispose() {
    _saveActiveGame();
    _abortTimer?.cancel();
    _abort.dispose();
    game.removeListener(_onGameChanged);
    game.dispose();
    _clock?.dispose();
    super.dispose();
  }

  // ---------- Reacting to the game ----------

  void _onGameChanged() {
    // A new move on the board -> a relaxing move or capture sound.
    if (game.sans.length > _soundPly) {
      final lastSan = game.sans.last;
      if (lastSan.contains('x')) {
        AppSound.capture();
      } else {
        AppSound.move();
      }
      _saveActiveGame();
    }
    _soundPly = game.sans.length;

    if (game.isOver) {
      _clock?.pause();
      _abortTimer?.cancel();
      _abort.value = null;
      if (ActiveGameStore.current.value != null) {
        // Defer clearing so listeners on other tabs (e.g. Home ContinueCard)
        // never rebuild synchronously during initState or notifyListeners.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ActiveGameStore.clear();
        });
      }
      if (!_sheetShown) {
        _sheetShown = true;
        AppSound.end();
        _recordCompletedMatch();
        // Wait until this frame is finished before opening a sheet.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // Check again: a Rematch may have restarted the game meanwhile.
          if (mounted && game.isOver && !_leaving) _showResultSheet();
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
        game.endWith(
            'No move was made, so the game was aborted. The result is not counted.');
      } else {
        _abort.value = left;
      }
    });
  }

  // ---------- Buttons and menu ----------

  void _leave() {
    if (_leaving || !mounted) return;
    _leaving = true;
    // The first screen in the stack is the main app, so this goes home.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// Back arrow or Android back button during a live game.
  Future<void> _onBack() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave this game?'),
        content: const Text('The game will be closed and you will lose it.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Stay')),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Leave')),
        ],
      ),
    );
    if (leave != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    _sheetShown = true; // we leave right away, so no result sheet
    if (game.sans.length < 2) {
      _aborted = true;
      game.endWith('Aborted.');
      messenger.showSnackBar(const SnackBar(
          content: Text('Game aborted. The result is not counted.')));
    } else {
      _resign();
      _recordCompletedMatch();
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
      builder: (dialogContext) => AlertDialog(
        title: const Text('Resign this game?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Resign')),
        ],
      ),
    );
    if (ok == true) _resign();
  }

  void _recordCompletedMatch() {
    if (_aborted || cfg.practice || game.sans.isEmpty) return;
    final resText = (game.result ?? '').toLowerCase();
    if (resText.contains('aborted')) return;

    final youWhite = cfg.youSide == 'w';
    final opponent = youWhite ? cfg.blackName : cfg.whiteName;

    late final MatchResult result;
    if (resText.contains('draw') || resText.contains('stalemate')) {
      result = MatchResult.draw;
    } else if ((youWhite && resText.contains('white wins')) ||
        (!youWhite && resText.contains('black wins'))) {
      result = MatchResult.won;
    } else {
      result = MatchResult.lost;
    }

    final timeLabel = cfg.minutes > 0 ? '${cfg.minutes} min' : 'Untimed';
    final mode = switch (cfg.label) {
      'VS COMPUTER' => 'AI Bot',
      'LAN GAME' => 'LAN',
      _ => 'Match',
    };

    MatchHistoryStore.add(MatchRecord(
      opponent: opponent,
      mode: mode,
      timeLabel: timeLabel,
      result: result,
      ratingChange: 0,
      playedAt: DateTime.now(),
      moves: List<String>.from(game.sans),
    ));

    final outcomeTitle = switch (result) {
      MatchResult.won => 'Victory vs $opponent',
      MatchResult.lost => 'Match finished vs $opponent',
      MatchResult.draw => 'Draw vs $opponent',
    };
    NotificationsStore.push(
      title: outcomeTitle,
      body: game.result ?? '$mode ($timeLabel)',
      kind: NotificationKind.game,
    );
  }

  void _offerDraw() {
    if (game.isOver) return;
    if (cfg.practice) {
      game.endWith('Draw by agreement.');
      return;
    }
    if (cfg.vsBot) {
      // Bot evaluates material from its own perspective (+ = bot ahead).
      final whiteMat = game.materialBalance();
      final botAdvantage = cfg.youSide == 'w' ? -whiteMat : whiteMat;
      if (botAdvantage <= 0 && game.sans.length >= 20) {
        game.endWith('Draw by agreement.');
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opponent declined the draw offer.')),
      );
      return;
    }
    game.endWith('Draw by agreement.');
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

  /// Start a new game from the normal start position.
  void _rematch() {
    _restarted = true;
    _sheetShown = false;
    _aborted = false;
    _paused = false;
    _timerPly = -1;
    _soundPly = 0;
    _clock?.reset();
    // IMPORTANT: reset() clears the result and unlocks the board in one step.
    // Do not call setLocked(false) before it: while the result is still set,
    // that would open a second result sheet.
    game.reset(_startPosition);
    game.kickBot();
  }

  void _onMenu(String value) {
    switch (value) {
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

  Future<String?> _showPromotionDialog(String side) async {
    if (!mounted) return 'q';
    final isWhite = side == 'w';
    const pieces = [
      ('q', 'Queen'),
      ('r', 'Rook'),
      ('b', 'Bishop'),
      ('n', 'Knight'),
    ];
    final text = Theme.of(context).textTheme;

    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.gameCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Promote pawn',
                style: text.titleLarge?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final (code, label) in pieces)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.pop(dialogContext, code),
                      child: Container(
                        width: 64,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.gameCardDark,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            pieceImage(isWhite ? code.toUpperCase() : code, 40),
                            const SizedBox(height: 4),
                            Text(
                              label,
                              style: text.labelSmall?.copyWith(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showResultSheet() {
    if (!game.isOver) return;
    final text = Theme.of(context).textTheme;
    final resText = (game.result ?? '').toLowerCase();
    final youWhite = cfg.youSide == 'w';
    final isDraw = resText.contains('draw') || resText.contains('stalemate');
    final youWon = !cfg.practice &&
        ((youWhite && resText.contains('white wins')) ||
            (!youWhite && resText.contains('black wins')));
    final youLost = !cfg.practice && !_aborted && !isDraw && !youWon;

    final (IconData icon, Color accent, String title) = _aborted
        ? (Icons.pause_circle_outline, AppColors.amber, 'Game Aborted')
        : isDraw
            ? (Icons.handshake_outlined, AppColors.amber, 'It\'s a Draw')
            : youWon
                ? (Icons.emoji_events_outlined, AppColors.darkPrimary, 'Victory!')
                : youLost
                    ? (Icons.flag_outlined, const Color(0xFFFF8E86), 'Defeat')
                    : (Icons.emoji_events_outlined, AppColors.darkPrimary, 'Game Over');

    showDialog<void>(
      context: context,
      barrierDismissible: false, // you must choose Close or Rematch
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Dialog(
        backgroundColor: AppColors.gameCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: accent.withValues(alpha: 0.35), width: 1.5),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(icon, color: accent, size: 34),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  game.result ?? '',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: Colors.white70),
                ),
                if (cfg.ratingChange != null && cfg.ratingChange != 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      cfg.ratingChange! > 0
                          ? '+${cfg.ratingChange} rating'
                          : '${cfg.ratingChange} rating',
                      style: text.labelLarge?.copyWith(color: accent),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          minimumSize: const Size.fromHeight(46),
                        ),
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _leave();
                        },
                        child: const Text('Close'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.clockWhiteSide,
                          foregroundColor: AppColors.lightText,
                          minimumSize: const Size.fromHeight(46),
                        ),
                        onPressed: () {
                          Navigator.pop(dialogContext);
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
        ),
        ),
      ),
    );
  }

  // ---------- Building the screen ----------

  /// The message that replaces the move list: a pause or the first-move timer.
  String? _notice(int? abortLeft) {
    if (_paused) return 'Paused. Open the menu to resume.';
    if (abortLeft != null) {
      return 'Make your first move in ${abortLeft}s or the game is aborted';
    }
    return null;
  }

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
                return wide
                    ? _wideLayout(text, topSide, bottomSide)
                    : _phoneLayout(text, topSide, bottomSide);
              }),
            ),
          ),
        );
      },
    );
  }

  Widget _moveStrip() {
    return ValueListenableBuilder<int?>(
      valueListenable: _abort,
      builder: (context, left, _) =>
          _MoveStrip(sans: game.sans, notice: _notice(left)),
    );
  }

  /// Phone: a slim header, the move strip, then the opponent, the board and
  /// you. The board is as wide as the screen allows and sits in the middle
  /// of the space that is left.
  Widget _phoneLayout(TextTheme text, String topSide, String bottomSide) {
    const seatHeight = 56.0;

    return Column(
      children: [
        _header(text),
        _moveStrip(),
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            // The biggest square that fits between the two player rows.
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
                    SizedBox(height: seatHeight, child: _seat(topSide, text)),
                    SizedBox(
                      width: side,
                      height: side,
                      child: BoardView(game: game, radius: fullWidth ? 0 : 6),
                    ),
                    SizedBox(height: seatHeight, child: _seat(bottomSide, text)),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  /// Wide screen (landscape): board left, players and moves right.
  Widget _wideLayout(TextTheme text, String topSide, String bottomSide) {
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Center(child: BoardView(game: game, radius: 6)),
          ),
        ),
        SizedBox(
          width: 380,
          child: Column(
            children: [
              _header(text),
              const SizedBox(height: 8),
              SizedBox(height: 56, child: _seat(topSide, text)),
              const SizedBox(height: 8),
              SizedBox(height: 56, child: _seat(bottomSide, text)),
              const SizedBox(height: 12),
              _moveStrip(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _header(TextTheme text) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          IconButton(
            // maybePop respects PopScope: it asks first during a live game.
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            tooltip: 'Back',
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(cfg.label,
                    style: text.labelSmall?.copyWith(color: Colors.white60)),
                Text(cfg.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(color: Colors.white)),
              ],
            ),
          ),
          IconButton(
            onPressed: game.flip,
            icon: const Icon(Icons.swap_vert, color: Colors.white),
            tooltip: 'Flip board',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: Colors.white),
            tooltip: 'Menu',
            onSelected: _onMenu,
            itemBuilder: (_) => [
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
      ),
    );
  }

  /// One player row: square avatar, name and rating, the pieces this player
  /// has taken (on this player's own side), and the clock.
  Widget _seat(String side, TextTheme text) {
    final isWhite = side == 'w';
    final name = isWhite ? cfg.whiteName : cfg.blackName;
    final sub = isWhite ? cfg.whiteSub : cfg.blackSub;

    // Pieces this player has taken, and how far ahead in material they are.
    final captured = game.captured;
    final taken = captured[side] ?? const <String>[];
    final lost = captured[isWhite ? 'b' : 'w'] ?? const <String>[];
    final lead = _value(taken) - _value(lost);

    final clock = _clock;
    final myTurn = !game.isOver && game.turn == side;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          InitialsBadge(name,
              size: 40,
              background: AppColors.gameCard,
              foreground: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                              color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                          text.bodySmall?.copyWith(color: Colors.white60)),
                    ),
                    // Games without a clock show whose turn it is with a dot.
                    if (myTurn && clock == null) ...[
                      const SizedBox(width: 8),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                            color: AppColors.success, shape: BoxShape.circle),
                      ),
                    ],
                  ],
                ),
                SizedBox(
                  height: 18,
                  child: _Captured(pieces: taken, lead: lead),
                ),
              ],
            ),
          ),
          if (clock != null)
            _ClockBox(
              ms: isWhite ? clock.whiteMs : clock.blackMs,
              active: myTurn && !_paused,
            ),
        ],
      ),
    );
  }

  int _value(List<String> pieces) {
    const values = {'p': 1, 'n': 3, 'b': 3, 'r': 5, 'q': 9};
    return pieces.fold(0, (sum, p) => sum + (values[p.toLowerCase()] ?? 0));
  }
}

/// The pieces a player has taken, as small overlapping icons (biggest first),
/// followed by "+N" when that player is ahead in material.
class _Captured extends StatelessWidget {
  const _Captured({required this.pieces, required this.lead});

  final List<String> pieces;
  final int lead;

  static const _order = ['q', 'r', 'b', 'n', 'p'];

  @override
  Widget build(BuildContext context) {
    if (pieces.isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;

    final sorted = [...pieces]..sort((a, b) => _order
        .indexOf(a.toLowerCase())
        .compareTo(_order.indexOf(b.toLowerCase())));

    final children = <Widget>[];
    for (var i = 0; i < sorted.length; i++) {
      // widthFactor < 1 lets neighbours overlap a little.
      children.add(Align(
        alignment: Alignment.centerLeft,
        widthFactor: 0.55,
        child: pieceImage(sorted[i], 16),
      ));
      final isLastOfKind = i == sorted.length - 1 ||
          sorted[i + 1].toLowerCase() != sorted[i].toLowerCase();
      if (isLastOfKind) children.add(const SizedBox(width: 8));
    }
    if (lead > 0) {
      children.add(Text('+$lead',
          style: text.labelMedium?.copyWith(color: Colors.white60)));
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: children,
    );
  }
}

/// The clock of one player. Only these digits rebuild on every tick.
/// The side to move has a light box; in the last 10 seconds it turns red.
class _ClockBox extends StatelessWidget {
  const _ClockBox({required this.ms, required this.active});

  final ValueNotifier<int> ms;
  final bool active; // true = it is this side's turn

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ValueListenableBuilder<int>(
      valueListenable: ms,
      builder: (context, value, _) {
        final low = active && value <= 10000;
        final bg = low
            ? AppColors.lossRed
            : active
            ? AppColors.clockWhiteSide
            : AppColors.gameCardDark;
        final fg = (low || !active) ? Colors.white : AppColors.lightText;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minWidth: 88),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            formatClock(value),
            textAlign: TextAlign.center,
            style: text.titleLarge?.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        );
      },
    );
  }
}

/// The moves in one scrolling line, like "1. e4 e5  2. Nf3 Nc6".
/// It scrolls to the newest move by itself, and the last move is highlighted.
/// When [notice] is set (pause, first-move timer) it is shown instead.
class _MoveStrip extends StatefulWidget {
  const _MoveStrip({required this.sans, this.notice});

  final List<String> sans;
  final String? notice;

  @override
  State<_MoveStrip> createState() => _MoveStripState();
}

class _MoveStripState extends State<_MoveStrip> {
  final _controller = ScrollController();
  int _lastLength = 0;

  @override
  void initState() {
    super.initState();
    _lastLength = widget.sans.length;
    _scrollToEnd();
  }

  @override
  void didUpdateWidget(_MoveStrip old) {
    super.didUpdateWidget(old);
    if (widget.sans.length != _lastLength || old.notice != widget.notice) {
      _lastLength = widget.sans.length;
      _scrollToEnd();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.animateTo(
        _controller.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sans = widget.sans;
    final notice = widget.notice;

    Widget content;
    if (notice != null) {
      content = Center(
        child: Text(notice,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(color: AppColors.amber)),
      );
    } else if (sans.isEmpty) {
      content = Center(
        child: Text('Moves will appear here',
            style: text.bodySmall?.copyWith(color: Colors.white38)),
      );
    } else {
      content = ListView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (var i = 0; i < sans.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${i ~/ 2 + 1}.',
                      style: text.bodySmall?.copyWith(color: Colors.white38)),
                  const SizedBox(width: 4),
                  _move(text, sans[i], i == sans.length - 1),
                  if (i + 1 < sans.length) ...[
                    const SizedBox(width: 2),
                    _move(text, sans[i + 1], i + 1 == sans.length - 1),
                  ],
                ],
              ),
            ),
        ],
      );
    }

    return Container(
      height: 34,
      width: double.infinity,
      color: AppColors.gameCardDark,
      child: content,
    );
  }

  Widget _move(TextTheme text, String san, bool current) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: current ? Colors.white.withValues(alpha: 0.16) : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        san,
        style: text.bodyMedium?.copyWith(
          color: current ? Colors.white : Colors.white70,
          fontWeight: current ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}