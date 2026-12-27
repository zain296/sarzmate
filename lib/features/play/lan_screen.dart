import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/features/game/game_screen.dart';

class LanScreen extends StatefulWidget {
  const LanScreen({super.key});

  @override
  State<LanScreen> createState() => _LanScreenState();
}

class _LanScreenState extends State<LanScreen> {
  static const _nearby = ['royal_rook', 'pawn_storm', 'knightrider'];

  int _tab = 0; // 0 = Nearby, 1 = Code
  // A 4-digit code is easy to read out and type.
  late final String _myCode = (1000 + Random().nextInt(9000)).toString();
  final _codeCtl = TextEditingController();
  final List<Timer> _timers = [];
  bool _found = false; // has the nearby search finished?
  final Set<String> _requested = {}; // players we sent a request to
  String? _incoming; // a player who sent us a request
  bool _joining = false;
  String? _codeError;

  @override
  void initState() {
    super.initState();
    // Fake discovery: players appear after 2 s, a request arrives at 6 s.
    _timers.add(Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _found = true);
    }));
    _timers.add(Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _incoming = 'EndgameEli');
    }));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _codeCtl.dispose();
    super.dispose();
  }

  void _openRoom(String opponent, {required bool host}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LanRoomScreen(opponent: opponent, isHost: host),
    ));
  }

  void _request(String name) {
    setState(() => _requested.add(name));
    // Fake: the other player accepts after 2 seconds.
    _timers.add(Timer(const Duration(seconds: 2), () {
      if (!mounted || !_requested.contains(name)) return;
      setState(() => _requested.remove(name));
      _openRoom(name, host: false);
    }));
  }

  void _accept() {
    final name = _incoming!;
    setState(() => _incoming = null);
    _openRoom(name, host: true);
  }

  Future<void> _joinWithCode() async {
    if (!RegExp(r'^\d{4}$').hasMatch(_codeCtl.text.trim())) {
      setState(() => _codeError = 'Enter the 4-digit code');
      return;
    }
    setState(() {
      _joining = true;
      _codeError = null;
    });
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    setState(() => _joining = false);
    _openRoom('Host (${_codeCtl.text.trim()})', host: false);
  }

  @override
  Widget build(BuildContext context) {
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
                options: const ['Nearby players', 'Join with code'],
                selected: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 16),
              if (_tab == 0) ..._nearbyTab() else ..._codeTab(),
              const SizedBox(height: 12),
              Text(
                'Note: LAN discovery is currently a local preview. Use Play Online for real player-vs-player matches.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _nearbyTab() {
    final text = Theme.of(context).textTheme;
    return [
      AppCard(
        child: Row(
          children: [
            if (_found)
              const Icon(Icons.check_circle, color: Color(0xFF41AA82))
            else
              const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _found
                    ? '${_nearby.length} players nearby'
                    : 'Searching for players on this network…',
                style: text.titleMedium,
              ),
            ),
          ],
        ),
      ),
      // A request that someone sent to you.
      if (_incoming != null) ...[
        const SizedBox(height: 12),
        AppCard(
          borderColor: Theme.of(context).colorScheme.primary,
          borderWidth: 1.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$_incoming wants to play', style: text.titleMedium),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _incoming = null),
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                        onPressed: _accept, child: const Text('Accept')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
      if (_found) ...[
        const SizedBox(height: 12),
        for (final name in _nearby) ...[
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                InitialsBadge(name, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: text.titleMedium),
                      Text('Same Wi-Fi', style: text.bodySmall),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: _requested.contains(name) ? null : () => _request(name),
                  child: Text(_requested.contains(name) ? 'Requested…' : 'Request'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    ];
  }

  List<Widget> _codeTab() {
    final text = Theme.of(context).textTheme;
    return [
      AppCard(
        child: Column(
          children: [
            Text('YOUR CODE', style: text.labelSmall),
            const SizedBox(height: 8),
            Text(_myCode,
                style: text.displayLarge?.copyWith(fontSize: 52, letterSpacing: 10)),
            const SizedBox(height: 8),
            Text('Tell your friend this code, or let them find you nearby.',
                textAlign: TextAlign.center, style: text.bodySmall),
            TextButton(
              onPressed: () => _openRoom('Local Friend', host: true),
              child: const Text('Start room with code'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Text("ENTER A FRIEND'S CODE", style: text.labelSmall),
      const SizedBox(height: 10),
      AuthField(
        controller: _codeCtl,
        hint: '4-digit code',
        errorText: _codeError,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _joinWithCode(),
        onChanged: (_) {
          if (_codeError != null) setState(() => _codeError = null);
        },
      ),
      const SizedBox(height: 12),
      PrimaryButton(label: 'Join game', loading: _joining, onPressed: _joinWithCode),
    ];
  }
}

/// The room: both players are connected, you pick a time, then start.
class LanRoomScreen extends StatefulWidget {
  const LanRoomScreen({super.key, required this.opponent, required this.isHost});
  final String opponent;
  final bool isHost;

  @override
  State<LanRoomScreen> createState() => _LanRoomScreenState();
}

class _LanRoomScreenState extends State<LanRoomScreen> {
  static const _times = [1, 3, 5, 10];
  int _time = 2; // 5 min

  void _start() {
    final host = widget.isHost; // the host plays white
    final myName = CurrentUser.value?.firstName ?? 'You';
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          config: GameConfig(
            label: 'LAN GAME',
            title: 'Play on LAN',
            whiteName: host ? myName : widget.opponent,
            whiteSub: host ? 'This phone' : 'Same Wi-Fi',
            blackName: host ? widget.opponent : myName,
            blackSub: host ? 'Same Wi-Fi' : 'This phone',
            vsBot: true,
            youSide: host ? 'w' : 'b',
            minutes: _times[_time],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    Widget player(String name, String sub) => Expanded(
      child: AppCard(
        child: Column(
          children: [
            InitialsBadge(name, size: 56, round: true),
            const SizedBox(height: 8),
            Text(name, style: text.titleMedium),
            Text(sub, style: text.bodySmall),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Game room')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 480,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  player(CurrentUser.value?.firstName ?? 'You', 'You'),
                  const SizedBox(width: 12),
                  player(widget.opponent, 'Connected'),
                ],
              ),
              const SizedBox(height: 20),
              Text('TIME CONTROL', style: text.labelSmall),
              const SizedBox(height: 10),
              SegmentedChoice(
                options: [for (final t in _times) '$t min'],
                selected: _time,
                onChanged: (i) => setState(() => _time = i),
              ),
              const SizedBox(height: 8),
              Text('Both phones use this time. You can rematch after the game.',
                  style: text.bodySmall),
              const SizedBox(height: 20),
              PrimaryButton(
                  label: 'Start game', icon: Icons.arrow_forward, onPressed: _start),
            ],
          ),
        ),
      ),
    );
  }
}