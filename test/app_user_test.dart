import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/data/models/app_user.dart';

void main() {
  test('AppUser.fromProfile maps fields and computes displayName and winRate',
      () {
    final user = AppUser.fromProfile(
      {
        'id': 'user-1',
        'username': 'zain_chess',
        'username_set': true,
        'full_name': 'Zain Ali',
        'player_code': 'SM-123456',
        'bullet_rating': 1150,
        'blitz_rating': 1310,
        'rapid_rating': 1420,
        'puzzle_rating': 1500,
        'best_rapid_rating': 1480,
        'games_played': 20,
        'wins': 13,
        'losses': 5,
        'draws': 2,
      },
      email: 'zain@example.com',
    );

    expect(user.displayName, 'Zain Ali');
    expect(user.firstName, 'Zain');
    expect(user.winRate, 65);
    expect(user.rapidRating, 1420);
    expect(user.playerCode, 'SM-123456');
    expect(user.email, 'zain@example.com');
  });

  test('AppUser falls back to username when fullName is empty', () {
    const user = AppUser(
      id: 'user-2',
      email: 'p@example.com',
      username: 'knight_rider',
      usernameSet: true,
    );

    expect(user.displayName, 'knight_rider');
    expect(user.firstName, 'knight_rider');
    expect(user.winRate, 0);
  });
}
