import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/features/play/lan_game_screen.dart';
import 'package:sarzmate/features/play/lan_service.dart';

/// Real Wi-Fi / LAN multiplayer discovery & challenge screen.
/// Shows ONLY active SarzMate players broadcasting on the same local network.
class LanScreen extends StatefulWidget {
  const LanScreen({super.key});

  @override
  State<LanScreen> createState() => _LanScreenState();
}

class _LanScreenState extends State<LanScreen> {
  static const _times = [1, 3, 5, 10];
  final _lan = LanService();
  final _codeCtl = TextEditingController();
  StreamSubscription<LanChallengeEvent>? _challengeSub;

  int _tab = 0; // 0 = Nearby, 1 = Code
  int _timeIndex = 2; // 5 min default
  final Set<String> _requested = {};
  LanChallengeEvent? _incoming;
  bool _joining = false;
  String? _codeError;

  String get _myName => CurrentUser.value?.firstName ?? 'Player';

  @override
  void initState() {
    super.initState();
    _challengeSub = _lan.incomingChallenges.listen(_onIncomingChallenge);
    unawaited(_lan.start(playerName: _myName));
  }

  @override
  void dispose() {
    _challengeSub?.cancel();
    _lan.dispose();
    _codeCtl.dispose();
    super.dispose();
  }

  void _onIncomingChallenge(LanChallengeEvent event) {
    if (!mounted) {
      unawaited(_lan.respondChallenge(event, accept: false));
      return;
    }
    NotificationsStore.push(
      title: 'LAN challenge from ${event.peerName}',
      body: '${event.minutes} min match on your Wi-Fi.',
      kind: NotificationKind.game,
    );
    setState(() => _incoming = event);
    _showIncomingDialog(event);
  }

  Future<void> _showIncomingDialog(LanChallengeEvent event) async {
    final accept = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('${event.peerName} wants to play'),
        content: Text('${event.minutes} min LAN match on the same Wi-Fi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Decline'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Accept'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (_incoming == event) setState(() => _incoming = null);
    await _lan.respondChallenge(event, accept: accept == true);
    if (accept == true && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LanGameScreen(
            socket: event.socket,
            mySide: 'w',
            myName: _myName,
            opponentName: event.peerName,
            minutes: event.minutes,
          ),
        ),
      );
    }
  }

  Future<void> _requestPeer(LanPeer peer) async {
    setState(() => _requested.add(peer.id));
    final mins = _times[_timeIndex];
    final socket = await _lan.sendChallenge(peer, minutes: mins);
    if (!mounted) {
      socket?.destroy();
      return;
    }
    setState(() => _requested.remove(peer.id));
    if (socket == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${peer.name} declined or did not respond.')),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LanGameScreen(
          socket: socket,
          mySide: 'b',
          myName: _myName,
          opponentName: peer.name,
          minutes: mins,
        ),
      ),
    );
  }

  Future<void> _joinWithCode() async {
    final code = _codeCtl.text.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(code)) {
      setState(() => _codeError = 'Enter the 4-digit code');
      return;
    }
    final peer = _lan.findByCode(code);
    if (peer == null) {
      setState(() =>
          _codeError = 'No active player with code $code found on this Wi-Fi.');
      return;
    }
    setState(() {
      _joining = true;
      _codeError = null;
    });
    await _requestPeer(peer);
    if (mounted) setState(() => _joining = false);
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
              Text('TIME CONTROL',
                  style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 8),
              SegmentedChoice(
                options: [for (final t in _times) '$t min'],
                selected: _timeIndex,
                onChanged: (i) => setState(() => _timeIndex = i),
              ),
              const SizedBox(height: 16),
              if (_tab == 0) ..._nearbyTab() else ..._codeTab(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _nearbyTab() {
    final text = Theme.of(context).textTheme;
    return [
      ValueListenableBuilder<String?>(
        valueListenable: _lan.error,
        builder: (context, err, _) {
          if (err == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              borderColor: Theme.of(context).colorScheme.error,
              child: Text(err, style: text.bodySmall),
            ),
          );
        },
      ),
      ValueListenableBuilder<List<LanPeer>>(
        valueListenable: _lan.peers,
        builder: (context, list, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Row(
                  children: [
                    if (list.isNotEmpty)
                      const Icon(Icons.check_circle, color: Color(0xFF41AA82))
                    else
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        list.isEmpty
                            ? 'Listening for active players on this Wi-Fi…'
                            : '${list.length} active player${list.length == 1 ? '' : 's'} nearby',
                        style: text.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
              if (list.isEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Keep both phones on the same Wi-Fi with Play on LAN open. '
                  'Your 4-digit code is ${_lan.myCode}.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              ] else ...[
                const SizedBox(height: 12),
                for (final peer in list) ...[
                  AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        InitialsBadge(peer.name, size: 38),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(peer.name, style: text.titleMedium),
                              Text('Code ${peer.code} · Same Wi-Fi',
                                  style: text.bodySmall),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _requested.contains(peer.id)
                              ? null
                              : () => _requestPeer(peer),
                          child: Text(_requested.contains(peer.id)
                              ? 'Waiting…'
                              : 'Challenge'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          );
        },
      ),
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
            Text(
              _lan.myCode,
              style: text.displayLarge?.copyWith(fontSize: 52, letterSpacing: 10),
            ),
            const SizedBox(height: 8),
            Text(
              'Keep this screen open on the same Wi-Fi so your friend can connect.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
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
      PrimaryButton(
        label: 'Challenge by code',
        loading: _joining,
        onPressed: _joinWithCode,
      ),
    ];
  }
}
