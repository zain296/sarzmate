import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/data/models/online_game.dart';
import 'package:sarzmate/data/repositories/online_game_repository.dart';
import 'package:sarzmate/features/play/online_game_screen.dart';
import 'package:sarzmate/main.dart' show appNavigatorKey;

/// Polls Supabase for incoming challenges, friend requests, daily games, and
/// turn notifications while the user is signed in.
///
/// Shows a global Accept / Decline popup dialog whenever a challenge arrives.
class RealtimeInboxService {
  RealtimeInboxService._();

  static final _repo = OnlineGameRepository();
  static Timer? _timer;
  static bool _busy = false;
  static bool _dialogOpen = false;
  static final Set<String> _handledChallengeIds = {};

  static void start() {
    if (_timer != null) return;
    unawaited(_tick());
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _tick());
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
    _dialogOpen = false;
  }

  static Future<void> _tick() async {
    if (_busy) return;
    final user = CurrentUser.value;
    if (!AppConfig.isConfigured || user == null) return;
    _busy = true;
    try {
      await Future.wait([
        FriendsStore.syncIncomingRequests().catchError((_) {}),
        _repo.syncMyDailyGames().catchError((_) {}),
        _repo.syncMyTurnNotifications().catchError((_) {}),
        _checkChallenges().catchError((_) {}),
      ]);
    } finally {
      _busy = false;
    }
  }

  static Future<void> _checkChallenges() async {
    if (_dialogOpen) return;
    final pending = await _repo.fetchIncomingPendingChallenges();
    for (final ch in pending) {
      if (_handledChallengeIds.contains(ch.id)) continue;
      _handledChallengeIds.add(ch.id);

      final timeLabel = ch.isDaily || ch.minutes >= 1440
          ? '1 day / move'
          : '${ch.minutes} min';
      NotificationsStore.push(
        title: 'Game challenge from @${ch.senderName}',
        body: 'Challenged you to a $timeLabel rated match.',
        kind: NotificationKind.game,
      );

      final ctx = appNavigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        _dialogOpen = true;
        unawaited(_showChallengeDialog(ctx, ch, timeLabel));
        break;
      }
    }
  }

  static Future<void> _showChallengeDialog(
    BuildContext context,
    GameChallenge ch,
    String timeLabel,
  ) async {
    try {
      final accept = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          final text = Theme.of(ctx).textTheme;
          return Dialog(
            backgroundColor: AppColors.gameCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: AppColors.darkPrimary.withValues(alpha: 0.4),
                width: 1.4,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InitialsBadge(
                      ch.senderName,
                      size: 56,
                      round: true,
                      background: AppColors.darkPrimary,
                      foreground: AppColors.lightText,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Incoming Challenge',
                      style: text.labelSmall?.copyWith(color: Colors.white60),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '@${ch.senderName}',
                      style: text.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rating ${ch.senderRating} · $timeLabel',
                      style: text.bodySmall?.copyWith(color: Colors.white70),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white24),
                              minimumSize: const Size.fromHeight(44),
                            ),
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Decline'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.darkPrimary,
                              foregroundColor: AppColors.lightText,
                              minimumSize: const Size.fromHeight(44),
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Accept'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );

      final updated = await _repo.respondChallenge(
        challengeId: ch.id,
        accept: accept == true,
      );

      if (accept == true && updated.gameId != null && updated.gameId!.isNotEmpty) {
        final game = await _repo.fetchGame(updated.gameId!);
        final user = CurrentUser.value;
        final nav = appNavigatorKey.currentState;
        if (user != null && nav != null) {
          final mySide = game.whiteId == user.id ? 'w' : 'b';
          final myRating = game.minutes <= 2
              ? user.bulletRating
              : game.minutes <= 5
                  ? user.blitzRating
                  : user.rapidRating;
          nav.push(
            MaterialPageRoute(
              builder: (_) => OnlineGameScreen(
                initialGame: game,
                mySide: mySide,
                myName: user.firstName,
                myRating: myRating,
                opponentName: ch.senderName,
                opponentRating: ch.senderRating,
              ),
            ),
          );
        }
      }
    } catch (_) {
      final ctx = appNavigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          const SnackBar(content: Text('Challenge is no longer available.')),
        );
      }
    } finally {
      _dialogOpen = false;
    }
  }
}
