import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/theme/theme_controller.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_settings.dart';
import 'package:sarzmate/core/connectivity_service.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/features/auth/login_screen.dart';
import 'package:sarzmate/features/profile/avatar_picker_sheet.dart';
import 'package:sarzmate/features/profile/profile_pages.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _signOut(BuildContext context) async {
    final navigator = Navigator.of(context);
    await authRepository.signOut();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _formatNumber(int value) {
    final str = value.toString();
    if (str.length <= 3) return str;
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
      buf.write(str[i]);
    }
    return buf.toString();
  }

  String _ratingTier(int rating) {
    if (rating >= 2000) return 'Master';
    if (rating >= 1600) return 'Advanced';
    if (rating >= 1200) return 'Intermediate';
    if (rating >= 900) return 'Casual';
    return 'Beginner';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder<AppUser?>(
      valueListenable: CurrentUser.user,
      builder: (context, user, _) {
        final isGuest = user == null;
        final displayName = isGuest ? 'Guest' : user.displayName;
        final subtitleLine = isGuest
            ? 'Offline guest · Sign in to save ratings'
            : '@${user.username}';
        final rapid = user?.rapidRating ?? 1200;
        final best = user?.bestRapidRating ?? 1200;
        final games = user?.gamesPlayed ?? 0;
        final wins = user?.wins ?? 0;
        final winRate = user?.winRate ?? 0;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: ContentWidth(
            maxWidth: 560,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title row with the edit button
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('YOUR ACCOUNT', style: text.labelSmall),
                          const SizedBox(height: 6),
                          Text('Profile', style: text.headlineMedium),
                        ],
                      ),
                    ),
                    if (!isGuest)
                      AppCard(
                        onTap: () => _open(context, const PersonalInfoScreen()),
                        padding: EdgeInsets.zero,
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(Icons.edit_outlined, size: 18),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // Avatar, name, chips
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: isGuest
                            ? null
                            : () => showAvatarPickerSheet(context),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            InitialsBadge(
                              displayName,
                              avatarUrl: user?.avatarUrl,
                              size: 84,
                              background: scheme.brightness == Brightness.light
                                  ? AppColors.lightSelected
                                  : AppColors.darkPrimary,
                              foreground: scheme.onPrimary,
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: isGuest ? 18 : 26,
                                height: isGuest ? 18 : 26,
                                decoration: BoxDecoration(
                                  color: isGuest
                                      ? scheme.outline
                                      : scheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: scheme.surface, width: 2.5),
                                ),
                                child: isGuest
                                    ? null
                                    : Icon(
                                        Icons.camera_alt_outlined,
                                        size: 13,
                                        color: scheme.onPrimary,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(displayName, style: text.headlineMedium),
                      const SizedBox(height: 4),
                      Text(subtitleLine, style: text.bodySmall),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          PillChip(isGuest ? 'Guest mode' : _ratingTier(rapid)),
                          if (!isGuest)
                            PillChip('Blitz ${_formatNumber(user.blitzRating)}'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Rating card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.gamePanel,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.gameCard,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.emoji_events_outlined,
                            color: Colors.white),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('RAPID RATING',
                                style: text.labelSmall
                                    ?.copyWith(color: Colors.white60)),
                            Text(_formatNumber(rapid),
                                style: text.headlineLarge
                                    ?.copyWith(color: Colors.white)),
                            Text(
                              isGuest
                                  ? 'Sign in to track rated games'
                                  : 'Bullet ${_formatNumber(user.bulletRating)} · Puzzles ${_formatNumber(user.puzzleRating)}',
                              style: text.bodySmall
                                  ?.copyWith(color: Colors.white60),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.gameCard,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Best ${_formatNumber(best)}',
                          style: text.labelMedium
                              ?.copyWith(color: AppColors.darkPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Stats
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      StatBlock('$games', 'Games'),
                      StatBlock('$wins', 'Wins'),
                      StatBlock('$winRate%', 'Win rate'),
                      StatBlock(_formatNumber(best), 'Best'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ACCOUNT
                Text('ACCOUNT', style: text.labelSmall),
                const SizedBox(height: 8),
                _group(context, [
                  _Tile(
                    icon: Icons.person_outline,
                    title: 'Personal information',
                    subtitle: isGuest
                        ? 'Sign in to manage your profile'
                        : 'Name and username',
                    onTap: isGuest
                        ? null
                        : () => _open(context, const PersonalInfoScreen()),
                  ),
                  _Tile(
                    icon: Icons.mail_outline,
                    title: 'Email address',
                    subtitle: isGuest
                        ? 'No account linked'
                        : (user.email.isNotEmpty ? user.email : 'Not set'),
                    onTap: isGuest
                        ? null
                        : () => _open(context, const EmailScreen()),
                  ),
                  _Tile(
                    icon: Icons.shield_outlined,
                    title: 'Privacy & security',
                    subtitle: 'Password and connected account',
                    onTap: isGuest
                        ? null
                        : () => _open(context, const PrivacyScreen()),
                  ),
                ]),
                const SizedBox(height: 20),

                // PREFERENCES
                Text('PREFERENCES', style: text.labelSmall),
                const SizedBox(height: 8),
                _group(context, [
                  _Tile(
                    icon: Icons.notifications_none,
                    title: 'Game notifications',
                    subtitle: 'Moves, challenges and results',
                    trailing: _switch(AppSettings.notifications),
                  ),
                  _Tile(
                    icon: Icons.volume_up_outlined,
                    title: 'Board sounds',
                    subtitle: 'Moves and game alerts',
                    trailing: _switch(AppSettings.sounds),
                  ),
                  _Tile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Appearance',
                    subtitle: 'Dark mode',
                    trailing: ValueListenableBuilder<ThemeMode>(
                      valueListenable: ThemeController.mode,
                      builder: (context, mode, _) => Switch(
                        value: mode == ThemeMode.dark,
                        onChanged: ThemeController.setDark,
                      ),
                    ),
                  ),
                  _Tile(
                    icon: Icons.language,
                    title: 'Language',
                    subtitle: 'English',
                    onTap: () => _open(context, const LanguageScreen()),
                  ),
                  if (kDebugMode)
                    _Tile(
                      icon: Icons.wifi_off,
                      title: 'Simulate offline (debug)',
                      subtitle: 'Disables Play online',
                      trailing: ValueListenableBuilder<bool>(
                        valueListenable: AppConnection.online,
                        builder: (context, online, _) => Switch(
                          value: !online,
                          onChanged: (off) => AppConnection.online.value = !off,
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 20),

                // SUPPORT
                Text('SUPPORT', style: text.labelSmall),
                const SizedBox(height: 8),
                _group(context, [
                  _Tile(
                    icon: Icons.help_outline,
                    title: 'Help & support',
                    subtitle: 'FAQs and contact',
                    onTap: () => _open(context, const HelpScreen()),
                  ),
                  _Tile(
                    icon: Icons.code_outlined,
                    title: 'About developer',
                    subtitle: 'Zain Tariq · COMSATS University Sahiwal',
                    onTap: () => _open(context, const AboutDeveloperScreen()),
                  ),
                ]),
                const SizedBox(height: 20),

                if (isGuest)
                  PrimaryButton(
                    label: 'Sign in or create account',
                    icon: Icons.login,
                    onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _signOut(context),
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: AppColors.lossRed,
                        side: BorderSide(
                            color: AppColors.lossRed.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Center(child: Text('SarzMate v1.0.0', style: text.bodySmall)),
              ],
            ),
          ),
        );
      },
    );
  }

  /// A switch bound to a ValueNotifier
  Widget _switch(ValueNotifier<bool> notifier) => ValueListenableBuilder<bool>(
        valueListenable: notifier,
        builder: (context, value, _) =>
            Switch(value: value, onChanged: (v) => notifier.value = v),
      );

  /// A card holding several tiles, with dividers between them.
  Widget _group(BuildContext context, List<Widget> tiles) {
    final outline = Theme.of(context).colorScheme.outline;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) Divider(height: 1, color: outline),
            tiles[i],
          ],
        ],
      ),
    );
  }
}

/// One settings row: icon box, title, small line, and an arrow or a switch.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            IconBox(icon, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  Text(subtitle, style: text.bodySmall),
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(Icons.chevron_right, size: 20, color: text.bodySmall?.color),
          ],
        ),
      ),
    );
  }
}
