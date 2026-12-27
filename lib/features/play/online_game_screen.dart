import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/board_size.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_sound.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/match_record.dart';
import 'package:sarzmate/data/models/online_game.dart';
import 'package:sarzmate/data/repositories/online_game_repository.dart';
import 'package:sarzmate/features/game/board_view.dart';
import 'package:sarzmate/features/game/piece_image.dart';

/// Real server-backed online multiplayer game screen.
///
/// Uses periodic polling (every 1.5s while waiting for opponent) against
/// `public.online_games` and server-timestamped clocks so disconnects and
/// timing stay simple and reliable on mobile networks.
class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({
    super.key,
    required this.initialGame,
    required this.mySide,
    required this.myName,
    required this.myRating,
    required this.opponentName,
    required this.opponentRating,
  });

  final OnlineGame initialGame;
  final String mySide; // 'w' or 'b'
  final String myName;
  final int myRating;
  final String opponentName;
  final int opponentRating;

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  final _repo = OnlineGameRepository();
  late OnlineGame _serverGame;
  late final ChessGame game;
  late final GameClock _clock;
  Timer? _pollTimer;
  int _lastSyncedPly = 0;
  bool _submitting = false;
  bool _dialogShown = false;
  bool _finishing = false;
  bool _leaving = false;
  String? _statusMessage;

  bool get _isWhite => widget.mySide == 'w';
  bool get _isMyTurn => !game.isOver && game.turn == widget.mySide;

  @override
  void initState() {
    super.initState();
    _serverGame = widget.initialGame;
    game = ChessGame(humanSide: widget.mySide);
    game.flipped = !_isWhite;
    if (_serverGame.moves.isNotEmpty) {
      game.restoreMoves(_serverGame.moves);
    }
    _lastSyncedPly = game.sans.length;
    game.onHumanMove = _onLocalMove;
    game.onPickPromotion = _showPromotionDialog;

    _clock = GameClock(
      minutes: _serverGame.minutes,
      incrementSeconds: _serverGame.incrementSeconds,
      initialWhiteMs: _serverGame.remainingMsFor('w'),
      initialBlackMs: _serverGame.remainingMsFor('b'),
      onFlag: _onFlag,
    );

    if (_serverGame.isActive) {
      _clock.start(_serverGame.turn);
    }

    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _syncFromServer(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    game.dispose();
    _clock.dispose();
    super.dispose();
  }

  Future<void> _syncFromServer() async {
    if (_submitting || _finishing) return;
    try {
      final remote = await _repo.fetchGame(_serverGame.id);
      if (!mounted) return;
      _applyRemoteGame(remote);
    } catch (_) {
      if (mounted) {
        setState(() => _statusMessage = 'Reconnecting…');
      }
    }
  }

  void _applyRemoteGame(OnlineGame remote) {
    final prevPly = _lastSyncedPly;
    final movesAdded = remote.moves.length > game.sans.length;
    _serverGame = remote;
    _statusMessage = null;

    if (movesAdded) {
      game.restoreMoves(remote.moves);
      _lastSyncedPly = game.sans.length;
      if (game.sans.length > prevPly) {
        final san = game.sans.last;
        san.contains('x') ? AppSound.capture() : AppSound.move();
        if (game.turn == widget.mySide) {
          NotificationsStore.push(
            title: _serverGame.isDaily ? 'Daily move received' : 'Opponent moved',
            body: '${widget.opponentName} played $san. Your turn!',
            kind: NotificationKind.game,
          );
        }
      }
    }

    // Sync clocks from authoritative server remaining times.
    _clock.whiteMs.value = remote.remainingMsFor('w');
    _clock.blackMs.value = remote.remainingMsFor('b');

    if (remote.isFinished) {
      _clock.pause();
      _pollTimer?.cancel();
      if (!game.isOver) {
        game.endWith(remote.resultReason ?? 'Game finished.');
      }
      _handleFinished(remote);
      return;
    }

    if (remote.isActive && _clock.running != remote.turn) {
      _clock.start(remote.turn);
    }

    if (!movesAdded && mounted) setState(() {});
  }

  Future<void> _onLocalMove(String uci) async {
    if (_submitting || game.sans.isEmpty) return;
    _submitting = true;
    final lastSan = game.sans.last;
    lastSan.contains('x') ? AppSound.capture() : AppSound.move();
    _lastSyncedPly = game.sans.length;

    try {
      final updated = await _repo.submitMove(
        gameId: _serverGame.id,
        fen: game.fen,
        san: lastSan,
        nextTurn: game.turn,
      );
      _serverGame = updated;
      _clock.whiteMs.value = updated.remainingMsFor('w');
      _clock.blackMs.value = updated.remainingMsFor('b');
      if (!game.isOver && updated.isActive) _clock.start(updated.turn);

      if (game.isOver) {
        await _finishOnServer(_winnerCodeFromResult(game.result ?? ''), game.result ?? 'Game over.');
      }
    } catch (_) {
      // Revert local move if server rejected it so board stays authoritative.
      game.restoreMoves(_serverGame.moves);
      _lastSyncedPly = game.sans.length;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send move. Check connection and retry.')),
        );
      }
    } finally {
      _submitting = false;
      if (mounted) setState(() {});
    }
  }

  String _winnerCodeFromResult(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('white wins')) return 'w';
    if (lower.contains('black wins')) return 'b';
    return 'draw';
  }

  Future<void> _onFlag(String flaggedSide) async {
    if (_finishing || game.isOver) return;
    final reason = game.timeoutResult(flaggedSide);
    final winner = _winnerCodeFromResult(reason);
    await _finishOnServer(winner, reason);
  }

  Future<void> _resign() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resign this rated game?'),
        content: const Text('Your opponent will win and ratings will update.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Resign')),
        ],
      ),
    );
    if (ok != true) return;
    final winner = _isWhite ? 'b' : 'w';
    final reason = _isWhite
        ? 'White resigned. Black wins.'
        : 'Black resigned. White wins.';
    await _finishOnServer(winner, reason);
  }

  Future<void> _finishOnServer(String winner, String reason) async {
    if (_finishing) return;
    _finishing = true;
    _clock.pause();
    _pollTimer?.cancel();
    try {
      final finished = await _repo.finishGame(
        gameId: _serverGame.id,
        winner: winner,
        reason: reason,
      );
      _serverGame = finished;
      if (!game.isOver) game.endWith(finished.resultReason ?? reason);
      // Refresh local profile so updated server-side ratings appear immediately.
      try {
        await authRepository.restoreSession();
      } catch (_) {}
      _handleFinished(finished, fallbackWinner: winner, fallbackReason: reason);
    } catch (_) {
      if (!game.isOver) game.endWith(reason);
      _handleFinished(_serverGame, fallbackWinner: winner, fallbackReason: reason);
    }
  }

  void _handleFinished(
    OnlineGame finished, {
    String? fallbackWinner,
    String? fallbackReason,
  }) {
    if (_dialogShown || !mounted) return;
    _dialogShown = true;
    AppSound.end();

    final resolvedWinner = finished.winner ?? fallbackWinner ?? 'draw';
    final resolvedReason = finished.resultReason ?? fallbackReason ?? game.result ?? 'Game finished.';
    final myDelta = _isWhite ? finished.whiteRatingDelta : finished.blackRatingDelta;
    final matchResult = resolvedWinner == 'draw'
        ? MatchResult.draw
        : resolvedWinner == widget.mySide
            ? MatchResult.won
            : MatchResult.lost;

    MatchHistoryStore.add(MatchRecord(
      opponent: widget.opponentName,
      mode: 'Online',
      timeLabel: '${finished.minutes} min',
      result: matchResult,
      ratingChange: myDelta,
      playedAt: DateTime.now(),
      moves: List<String>.from(game.sans),
    ));

    NotificationsStore.push(
      title: matchResult == MatchResult.won
          ? 'Rated victory vs ${widget.opponentName}'
          : matchResult == MatchResult.draw
              ? 'Rated draw vs ${widget.opponentName}'
              : 'Rated game vs ${widget.opponentName}',
      body: myDelta == 0
          ? resolvedReason
          : '$resolvedReason (${myDelta > 0 ? '+$myDelta' : myDelta} rating)',
      kind: NotificationKind.game,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_leaving) {
        _showResultDialog(resolvedReason, myDelta, matchResult);
      }
    });
  }

  void _showResultDialog(String reasonText, int myDelta, MatchResult result) {
    final text = Theme.of(context).textTheme;
    final (IconData icon, Color accent, String title) = switch (result) {
      MatchResult.won => (Icons.emoji_events_outlined, AppColors.darkPrimary, 'Victory!'),
      MatchResult.draw => (Icons.handshake_outlined, AppColors.amber, 'It\'s a Draw'),
      MatchResult.lost => (Icons.flag_outlined, const Color(0xFFFF8E86), 'Defeat'),
    };

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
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
                    border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.5),
                  ),
                  child: Icon(icon, color: accent, size: 34),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: text.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  reasonText,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    myDelta > 0 ? '+$myDelta rating' : '$myDelta rating',
                    style: text.labelLarge?.copyWith(color: accent),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.clockWhiteSide,
                      foregroundColor: AppColors.lightText,
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: () {
                      if (_leaving) return;
                      _leaving = true;
                      Navigator.pop(ctx);
                      if (mounted) {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      }
                    },
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Future<String?> _showPromotionDialog(String side) async {
    if (!mounted) return 'q';
    final isWhite = side == 'w';
    const pieces = [('q', 'Queen'), ('r', 'Rook'), ('b', 'Bishop'), ('n', 'Knight')];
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
              Text('Promote pawn', style: text.titleLarge?.copyWith(color: Colors.white)),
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
                            Text(label,
                                style: text.labelSmall
                                    ?.copyWith(color: Colors.white70, fontSize: 10)),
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
                        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('RATED ONLINE',
                                style: text.labelSmall?.copyWith(color: Colors.white60)),
                            Text(
                              _statusMessage ??
                                  (_isMyTurn ? 'Your turn' : 'Opponent\'s turn'),
                              style: text.titleMedium?.copyWith(color: Colors.white),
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
            ),
          ),
        );
      },
    );
  }

  Widget _seat(String side, TextTheme text) {
    final isMine = side == widget.mySide;
    final name = isMine ? widget.myName : widget.opponentName;
    final rating = isMine ? widget.myRating : widget.opponentRating;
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
                    style: text.titleMedium
                        ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                Text('$rating', style: text.bodySmall?.copyWith(color: Colors.white60)),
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration:
                    BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  formatClock(val, isDaily: _serverGame.isDaily),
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
