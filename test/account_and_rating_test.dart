import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/core/fide_rating.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/data/models/online_game.dart';

void main() {
  group('FIDE Elo rating calculation', () {
    test('Equal rated provisional players gain/lose +20/-20', () {
      final win = FideRating.calculateDelta(
        playerRating: 1200,
        opponentRating: 1200,
        score: 1.0,
        gamesPlayed: 5,
      );
      final loss = FideRating.calculateDelta(
        playerRating: 1200,
        opponentRating: 1200,
        score: 0.0,
        gamesPlayed: 5,
      );
      final draw = FideRating.calculateDelta(
        playerRating: 1200,
        opponentRating: 1200,
        score: 0.5,
        gamesPlayed: 5,
      );
      expect(win, 20);
      expect(loss, -20);
      expect(draw, 0);
    });

    test('K-factor tiers follow FIDE conventions', () {
      expect(FideRating.kFactor(rating: 1200, gamesPlayed: 10), 40);
      expect(FideRating.kFactor(rating: 1800, gamesPlayed: 50), 20);
      expect(FideRating.kFactor(rating: 2450, gamesPlayed: 100), 10);
    });
  });

  group('Friends search normalization', () {
    test('Strips leading @ and PostgREST filter delimiters', () {
      expect(FriendsStore.normalizeSearchQuery(' @alice '), 'alice');
      expect(FriendsStore.normalizeSearchQuery('SM-482917'), 'SM-482917');
      expect(FriendsStore.normalizeSearchQuery('bob,evil()%'), 'bobevil');
    });
  });

  group('AppUser cache serialization', () {
    test('Round-trips full profile including playerCode and ratings', () {
      const user = AppUser(
        id: 'u-1',
        email: 'player@example.com',
        username: 'grandmaster_x',
        usernameSet: true,
        fullName: 'Sara Khan',
        playerCode: 'SM-482917',
        rapidRating: 1450,
        blitzRating: 1380,
        bulletRating: 1320,
        gamesPlayed: 42,
        wins: 25,
      );
      final restored = AppUser.fromJson(user.toJson());
      expect(restored.id, user.id);
      expect(restored.username, user.username);
      expect(restored.usernameSet, isTrue);
      expect(restored.playerCode, 'SM-482917');
      expect(restored.rapidRating, 1450);
      expect(restored.profileLoadFailed, isFalse);
    });
  });

  group('OnlineGame server clock computation', () {
    test('Subtracts elapsed time only from side to move', () {
      final started = DateTime.utc(2026, 12, 27, 12, 0, 0);
      final now = started.add(const Duration(seconds: 15));
      final g = OnlineGame(
        id: 'g-1',
        whiteId: 'w-1',
        blackId: 'b-1',
        status: 'active',
        fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        moves: const [],
        turn: 'w',
        minutes: 5,
        incrementSeconds: 0,
        whiteTimeMs: 300000,
        blackTimeMs: 300000,
        turnStartedAt: started,
      );
      expect(g.remainingMsFor('w', now: now), 285000);
      expect(g.remainingMsFor('b', now: now), 300000);
    });

    test('Daily game flags isDaily and formats clocks in hours/minutes', () {
      final g = OnlineGame(
        id: 'g-2',
        whiteId: 'w-1',
        blackId: 'b-1',
        status: 'active',
        fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        moves: const [],
        turn: 'w',
        minutes: 1440,
        incrementSeconds: 0,
        whiteTimeMs: 86400000,
        blackTimeMs: 85500000,
      );
      expect(g.isDaily, isTrue);
      expect(formatClock(86400000, isDaily: true), '24h 00m');
      expect(formatClock(85500000, isDaily: true), '23h 45m');
    });
  });
}
