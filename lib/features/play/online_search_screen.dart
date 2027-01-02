import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/data/models/online_game.dart';
import 'package:sarzmate/data/repositories/online_game_repository.dart';
import 'package:sarzmate/features/play/online_game_screen.dart';

/// Real Supabase-backed matchmaking & direct challenge screen.
///
/// - For random matchmaking: calls `find_or_create_online_game` and polls every 1.2s.
/// - For direct friend challenges: calls `send_game_challenge` and waits for
///   Accept / Decline (unless Daily 1-day game, which pairs immediately and opens!).
class OnlineSearchScreen extends StatefulWidget {
  const OnlineSearchScreen({super.key, required this.minutes, this.friend});
  final int minutes;
  final Friend? friend;

  @override
  State<OnlineSearchScreen> createState() => _OnlineSearchScreenState();
}

class _OnlineSearchScreenState extends State<OnlineSearchScreen>
    with SingleTickerProviderStateMixin {
  final _repo = OnlineGameRepository();
  late final AnimationController _pulse;
  Timer? _pollTimer;
  OnlineGame? _waitingGame;
  GameChallenge? _challenge;
  String? _error;
  String? _statusText;
  bool _openingGame = false;
  bool _paired = false;

  bool get _isDirectChallenge =>
      widget.friend != null && widget.friend!.id.isNotEmpty;

  int get _myRating {
    final u = CurrentUser.value;
    if (u == null) return 1200;
    if (widget.minutes <= 2) return u.bulletRating;
    if (widget.minutes <= 5) return u.blitzRating;
    return u.rapidRating;
  }

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _start();
  }

  Future<void> _start() async {
    final user = CurrentUser.value;
    if (!AppConfig.isConfigured || user == null) {
      setState(() =>
          _error = 'Sign in with an account to play rated online matches.');
      return;
    }

    if (_isDirectChallenge) {
      await _startFriendChallenge();
    } else {
      await _startMatchmaking();
    }
  }

  Future<void> _startFriendChallenge() async {
    final friend = widget.friend!;
    try {
      final ch = await _repo.sendChallenge(
        receiverId: friend.id,
        minutes: widget.minutes,
      );
      if (!mounted) return;
      _challenge = ch;

      // Daily (1 day per move): game is created as ACTIVE right away — no wait!
      if (ch.isAccepted && ch.gameId != null && ch.gameId!.isNotEmpty) {
        final game = await _repo.fetchGame(ch.gameId!);
        unawaited(_repo.syncMyDailyGames());
        NotificationsStore.push(
          title: 'Daily game started',
          body: 'You are paired with @${friend.name} (1 day per move).',
          kind: NotificationKind.game,
        );
        await _openGame(game);
        return;
      }

      NotificationsStore.push(
        title: 'Challenge sent',
        body: 'Waiting for @${friend.name} to accept your ${widget.minutes} min challenge.',
        kind: NotificationKind.friend,
      );

      _pollTimer = Timer.periodic(
        const Duration(milliseconds: 1500),
        (_) => _checkChallenge(),
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error =
            'Could not send challenge right now. Make sure Supabase migrations '
            '001–006 have been applied and you are connected.',
      );
    }
  }

  Future<void> _checkChallenge() async {
    final ch = _challenge;
    if (ch == null || _openingGame) return;
    try {
      final latest = await _repo.fetchChallenge(ch.id);
      if (!mounted) return;
      _challenge = latest;
      if (latest.isAccepted && latest.gameId != null && latest.gameId!.isNotEmpty) {
        _pollTimer?.cancel();
        _paired = true;
        setState(() => _statusText = 'Challenge accepted! Starting match…');
        final game = await _repo.fetchGame(latest.gameId!);
        NotificationsStore.push(
          title: 'Challenge accepted',
          body: '@${widget.friend!.name} accepted your challenge!',
          kind: NotificationKind.game,
        );
        await _openGame(game);
      } else if (latest.isDeclined) {
        _pollTimer?.cancel();
        NotificationsStore.push(
          title: 'Challenge declined',
          body: '@${widget.friend!.name} declined your challenge.',
          kind: NotificationKind.friend,
        );
        setState(() => _error = '@${widget.friend!.name} declined your challenge.');
      }
    } catch (_) {
      // Retry quietly on transient network hiccups.
    }
  }

  Future<void> _startMatchmaking() async {
    try {
      final game = await _repo.findOrCreateGame(minutes: widget.minutes);
      if (!mounted) return;
      _waitingGame = game;
      if (game.isActive && game.blackId != null) {
        _paired = true;
        setState(() => _statusText = 'Opponent found! Starting match…');
        await _openGame(game);
        return;
      }
      _pollTimer = Timer.periodic(
        const Duration(milliseconds: 1200),
        (_) => _checkWaiting(),
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error =
            'Online matchmaking is unavailable right now. Make sure Supabase '
            'migrations 001–006 have been applied and you are connected.',
      );
    }
  }

  Future<void> _checkWaiting() async {
    final g = _waitingGame;
    if (g == null || _openingGame || _paired) return;
    try {
      final latest = await _repo.fetchGame(g.id);
      if (!mounted) return;
      _waitingGame = latest;
      if (latest.isActive && latest.blackId != null) {
        _paired = true;
        _pollTimer?.cancel();
        setState(() => _statusText = 'Opponent found! Starting match…');
        await _openGame(latest);
      } else if (latest.status == 'aborted' || latest.status == 'finished') {
        _pollTimer?.cancel();
        setState(() => _error = 'Matchmaking cancelled or expired. Please try again.');
      }
    } catch (_) {
      // Keep polling quietly on transient network hiccups.
    }
  }

  Future<void> _openGame(OnlineGame game) async {
    if (_openingGame) return;
    _openingGame = true;
    _pollTimer?.cancel();
    _paired = true;

    final user = CurrentUser.value!;
    final mySide = game.whiteId == user.id ? 'w' : 'b';
    final opponentId = mySide == 'w' ? (game.blackId ?? '') : game.whiteId;

    String oppName = widget.friend?.name ?? 'Opponent';
    int oppRating = widget.friend?.rating ?? 1200;
    try {
      final opp = await _repo.fetchPlayerSummary(opponentId, minutes: game.minutes);
      oppName = opp.name;
      oppRating = opp.rating;
    } catch (_) {}

    if (game.isDaily) {
      unawaited(_repo.syncMyDailyGames());
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OnlineGameScreen(
          initialGame: game,
          mySide: mySide,
          myName: user.firstName,
          myRating: _myRating,
          opponentName: oppName,
          opponentRating: oppRating,
        ),
      ),
    );
  }

  Future<void> _cancel() async {
    _pollTimer?.cancel();
    if (_paired || _openingGame) return;
    if (_challenge != null && _challenge!.isPending) {
      try {
        await _repo.cancelChallenge(_challenge!.id);
      } catch (_) {}
    }
    final g = _waitingGame;
    if (g != null && g.isWaiting) {
      try {
        await _repo.cancelWaitingGame(g.id);
      } catch (_) {}
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final timeLabel = widget.minutes >= 1440
        ? '1 day / move'
        : '${widget.minutes} min rated';

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop || _paired || _openingGame) return;
        if (_waitingGame?.isWaiting == true) {
          unawaited(_repo.cancelWaitingGame(_waitingGame!.id).catchError((_) {}));
        }
        if (_challenge?.isPending == true) {
          unawaited(_repo.cancelChallenge(_challenge!.id).catchError((_) {}));
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Play online')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _error != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud_off_outlined, size: 48, color: scheme.error),
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: 200,
                        child: PrimaryButton(
                          label: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 170,
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (context, _) {
                            final t = _pulse.value;
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 80 + 90 * t,
                                  height: 80 + 90 * t,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: scheme.primary
                                        .withValues(alpha: 0.2 * (1 - t)),
                                  ),
                                ),
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.people_outline,
                                    color: scheme.onPrimary,
                                    size: 32,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      Text(
                        _statusText ??
                            (_isDirectChallenge
                                ? 'Waiting for @${widget.friend!.name} to accept…'
                                : 'Searching for a real opponent…'),
                        textAlign: TextAlign.center,
                        style: text.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      PillChip(timeLabel),
                      const SizedBox(height: 10),
                      Text(
                        widget.minutes >= 1440
                            ? 'Daily games pair right away and show above Friends.'
                            : 'Matches are synced via server-side clocks and FIDE ratings.',
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 220,
                        child: OutlinedButton(
                          onPressed: _paired ? null : _cancel,
                          child: const Text('Cancel'),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
