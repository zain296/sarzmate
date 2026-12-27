import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/data/models/online_game.dart';
import 'package:sarzmate/data/repositories/online_game_repository.dart';
import 'package:sarzmate/features/play/online_game_screen.dart';

/// Real Supabase-backed matchmaking screen for rated online play.
///
/// Calls `find_or_create_online_game` RPC, then polls every 1.5s until an
/// opponent joins (or the player cancels). Disconnects are safely persisted.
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
  String? _error;
  bool _openingGame = false;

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

    _startMatchmaking();
  }

  Future<void> _startMatchmaking() async {
    final user = CurrentUser.value;
    if (!AppConfig.isConfigured || user == null) {
      setState(() => _error = 'Sign in with an account to play rated online matches.');
      return;
    }

    try {
      final game = await _repo.findOrCreateGame(minutes: widget.minutes);
      if (!mounted) return;
      _waitingGame = game;
      if (game.isActive) {
        await _openGame(game);
        return;
      }
      _pollTimer = Timer.periodic(
        const Duration(milliseconds: 1500),
        (_) => _checkWaiting(),
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error =
            'Online matchmaking is unavailable right now. Make sure the Supabase '
            'online_games migration has been applied and you are connected.',
      );
    }
  }

  Future<void> _checkWaiting() async {
    final g = _waitingGame;
    if (g == null || _openingGame) return;
    try {
      final latest = await _repo.fetchGame(g.id);
      if (!mounted) return;
      if (latest.isActive && latest.blackId != null) {
        _pollTimer?.cancel();
        await _openGame(latest);
      }
    } catch (_) {
      // Keep polling quietly on transient network hiccups.
    }
  }

  Future<void> _openGame(OnlineGame game) async {
    if (_openingGame) return;
    _openingGame = true;
    final user = CurrentUser.value!;
    final mySide = game.whiteId == user.id ? 'w' : 'b';
    final opponentId = mySide == 'w' ? game.blackId! : game.whiteId;
    final opp = await _repo.fetchPlayerSummary(opponentId, minutes: game.minutes);
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OnlineGameScreen(
          initialGame: game,
          mySide: mySide,
          myName: user.firstName,
          myRating: _myRating,
          opponentName: opp.name,
          opponentRating: opp.rating,
        ),
      ),
    );
  }

  Future<void> _cancel() async {
    _pollTimer?.cancel();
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

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _waitingGame?.isWaiting == true && !_openingGame) {
          unawaited(_repo.cancelWaitingGame(_waitingGame!.id).catchError((_) {}));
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
                        widget.friend == null
                            ? 'Searching for a real opponent…'
                            : 'Waiting for ${widget.friend!.name}…',
                        textAlign: TextAlign.center,
                        style: text.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      PillChip('${widget.minutes} min rated'),
                      const SizedBox(height: 10),
                      Text(
                        'Matches are synced via server-side clocks and FIDE ratings.',
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 220,
                        child: OutlinedButton(
                          onPressed: _cancel,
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
