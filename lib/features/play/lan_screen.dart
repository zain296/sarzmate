import 'package:flutter/material.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/features/game/game_screen.dart';

class LanScreen extends StatefulWidget {
  const LanScreen({super.key, required this.minutes});
  final int minutes;

  @override
  State<LanScreen> createState() => _LanScreenState();
}

class _LanScreenState extends State<LanScreen> {
  static const _code = 'SZ-4F7K'; // fake join code
  int _mode = 0; // 0 = Host, 1 = Join
  bool _joined = false; // host: has an opponent connected?
  bool _connecting = false; // join: spinner
  final _codeCtl = TextEditingController();

  @override
  void dispose() {
    _codeCtl.dispose();
    super.dispose();
  }

  void _startGame() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          config: GameConfig(
            label: 'LAN GAME',
            title: 'Play on LAN',
            whiteName: 'Diya',
            whiteSub: 'This phone',
            blackName: 'sara_knight',
            blackSub: 'Same Wi-Fi',
            vsBot: true, // fake opponent until real LAN (Phase 6e)
            minutes: widget.minutes,
          ),
        ),
      ),
    );
  }

  Future<void> _join() async {
    setState(() => _connecting = true);
    await Future.delayed(const Duration(seconds: 1)); // fake connecting
    if (!mounted) return;
    _startGame();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Play on LAN')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 480,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedChoice(
                options: const ['Host a game', 'Join a game'],
                selected: _mode,
                onChanged: (i) => setState(() => _mode = i),
              ),
              const SizedBox(height: 16),
              if (_mode == 0) ..._host(scheme, text) else ..._join2(text),
              const SizedBox(height: 12),
              Text(
                'Both phones must be on the same hotspot or Wi-Fi. No internet is needed. (Demo screens: the real connection comes in Phase 6.)',
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _host(ColorScheme scheme, TextTheme text) => [
    AppCard(
      child: Column(
        children: [
          Text('YOUR JOIN CODE', style: text.labelSmall),
          const SizedBox(height: 8),
          Text(_code, style: text.displayLarge?.copyWith(fontSize: 40)),
          const SizedBox(height: 8),
          Text('Ask your friend to type this code.',
              style: text.bodySmall),
        ],
      ),
    ),
    const SizedBox(height: 12),
    AppCard(
      child: Row(
        children: [
          if (_joined)
            const Icon(Icons.check_circle, color: Color(0xFF41AA82))
          else
            const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
                _joined ? 'sara_knight connected' : 'Waiting for opponent…',
                style: text.titleMedium),
          ),
        ],
      ),
    ),
    if (!_joined)
      TextButton(
        onPressed: () => setState(() => _joined = true),
        child: const Text('Demo: pretend someone joined'),
      ),
    const SizedBox(height: 8),
    PrimaryButton(
        label: 'Start game',
        icon: Icons.arrow_forward,
        onPressed: _joined ? _startGame : null),
  ];

  List<Widget> _join2(TextTheme text) => [
    AuthField(
      controller: _codeCtl,
      hint: 'Join code, e.g. SZ-4F7K',
      textInputAction: TextInputAction.done,
    ),
    const SizedBox(height: 12),
    PrimaryButton(
        label: 'Join game', loading: _connecting, onPressed: _join),
    const SizedBox(height: 8),
    OutlinedButton.icon(
      onPressed: null, // QR scanning comes later
      icon: const Icon(Icons.qr_code_scanner),
      label: const Text('Scan QR code (later)'),
    ),
  ];
}