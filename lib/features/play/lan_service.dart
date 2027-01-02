import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';

/// Represents a real active SarzMate player discovered on the same Wi-Fi / LAN.
class LanPeer {
  LanPeer({
    required this.id,
    required this.name,
    required this.code,
    required this.address,
    required this.port,
    required this.lastSeen,
  });

  final String id;
  final String name;
  final String code;
  final String address;
  final int port;
  DateTime lastSeen;
}

/// Incoming LAN challenge received over TCP.
class LanChallengeEvent {
  LanChallengeEvent({
    required this.peerName,
    required this.peerCode,
    required this.minutes,
    required this.socket,
  });

  final String peerName;
  final String peerCode;
  final int minutes;
  final Socket socket;
}

/// Real peer-to-peer LAN discovery (UDP broadcast) and TCP game transport.
/// Zero dummy players — only devices actively broadcasting on the same LAN appear.
class LanService {
  static const int discoveryPort = 45454;
  static const int defaultGamePort = 45455;

  final String myId =
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(99999)}';
  final String myCode = (1000 + Random().nextInt(9000)).toString();
  String myName = 'Player';

  final ValueNotifier<List<LanPeer>> peers = ValueNotifier(const []);
  final ValueNotifier<bool> running = ValueNotifier(false);
  final ValueNotifier<String?> error = ValueNotifier(null);

  final StreamController<LanChallengeEvent> _incomingChallenges =
      StreamController<LanChallengeEvent>.broadcast();
  Stream<LanChallengeEvent> get incomingChallenges => _incomingChallenges.stream;

  RawDatagramSocket? _udp;
  ServerSocket? _tcpServer;
  Timer? _beaconTimer;
  Timer? _pruneTimer;
  int _gamePort = defaultGamePort;
  final Map<String, LanPeer> _peerMap = {};
  final Set<Socket> _ownedSockets = {};

  Future<void> start({required String playerName}) async {
    if (kIsWeb) {
      error.value = 'LAN multiplayer is not supported on web.';
      return;
    }
    myName = playerName.trim().isEmpty ? 'Player' : playerName.trim();
    if (running.value) return;
    error.value = null;

    try {
      // 1. Start TCP game server (fall back to ephemeral port if 45455 is busy).
      try {
        _tcpServer = await ServerSocket.bind(
          InternetAddress.anyIPv4,
          defaultGamePort,
          shared: true,
        );
      } catch (_) {
        _tcpServer = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
      }
      _gamePort = _tcpServer!.port;
      _tcpServer!.listen(_onTcpClient);

      // 2. Bind UDP socket for LAN broadcast discovery.
      _udp = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        discoveryPort,
        reuseAddress: true,
      );
      _udp!.broadcastEnabled = true;
      _udp!.listen(_onUdpEvent);

      running.value = true;
      _sendBeacon();
      _beaconTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => _sendBeacon(),
      );
      _pruneTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _pruneStalePeers(),
      );
    } catch (e) {
      error.value = 'Could not start LAN networking. Check Wi-Fi connection.';
      await stop();
    }
  }

  void _sendBeacon() {
    final udp = _udp;
    if (udp == null) return;
    final payload = utf8.encode(jsonEncode({
      'type': 'beacon',
      'id': myId,
      'name': myName,
      'code': myCode,
      'port': _gamePort,
    }));
    try {
      udp.send(payload, InternetAddress('255.255.255.255'), discoveryPort);
    } catch (_) {
      // Ignore transient broadcast failures on restricted networks.
    }
  }

  void _onUdpEvent(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final dg = _udp?.receive();
    if (dg == null) return;
    try {
      final map = jsonDecode(utf8.decode(dg.data)) as Map<String, dynamic>;
      if (map['type'] != 'beacon') return;
      final id = map['id'] as String? ?? '';
      if (id.isEmpty || id == myId) return;
      final name = (map['name'] as String?)?.trim() ?? 'Player';
      final code = (map['code'] as String?) ?? '';
      final port = (map['port'] as num?)?.toInt() ?? defaultGamePort;
      final addr = dg.address.address;

      final existing = _peerMap[id];
      if (existing != null) {
        existing.lastSeen = DateTime.now();
      } else {
        _peerMap[id] = LanPeer(
          id: id,
          name: name,
          code: code,
          address: addr,
          port: port,
          lastSeen: DateTime.now(),
        );
      }
      peers.value = _peerMap.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    } catch (_) {
      // Ignore unrelated UDP packets on the network.
    }
  }

  void _pruneStalePeers() {
    final cutoff = DateTime.now().subtract(const Duration(seconds: 8));
    final before = _peerMap.length;
    _peerMap.removeWhere((_, p) => p.lastSeen.isBefore(cutoff));
    if (_peerMap.length != before) {
      peers.value = _peerMap.values.toList();
    }
  }

  void _onTcpClient(Socket socket) {
    final buffer = StringBuffer();
    late final StreamSubscription<List<int>> sub;
    sub = socket.listen(
      (bytes) {
        buffer.write(utf8.decode(bytes, allowMalformed: true));
        final text = buffer.toString();
        final nl = text.indexOf('\n');
        if (nl == -1) return;
        final line = text.substring(0, nl).trim();
        sub.cancel();
        try {
          final msg = jsonDecode(line) as Map<String, dynamic>;
          if (msg['type'] == 'challenge') {
            _ownedSockets.add(socket);
            _incomingChallenges.add(LanChallengeEvent(
              peerName: (msg['fromName'] as String?) ?? 'LAN Player',
              peerCode: (msg['fromCode'] as String?) ?? '',
              minutes: (msg['minutes'] as num?)?.toInt() ?? 5,
              socket: socket,
            ));
          } else {
            socket.destroy();
          }
        } catch (_) {
          socket.destroy();
        }
      },
      onError: (_) => socket.destroy(),
      onDone: () {},
    );
  }

  /// Sends a challenge to [peer] over TCP and waits for Accept or Decline.
  /// Returns the connected [Socket] if accepted, or null if declined.
  Future<Socket?> sendChallenge(LanPeer peer, {int minutes = 5}) async {
    Socket? socket;
    try {
      socket = await Socket.connect(
        peer.address,
        peer.port,
        timeout: const Duration(seconds: 5),
      );
      socket.write(
        '${jsonEncode({
              'type': 'challenge',
              'fromName': myName,
              'fromCode': myCode,
              'minutes': minutes,
            })}\n',
      );
      await socket.flush();

      final completer = Completer<bool>();
      final buffer = StringBuffer();
      late final StreamSubscription<List<int>> sub;
      sub = socket.listen(
        (bytes) {
          buffer.write(utf8.decode(bytes, allowMalformed: true));
          final text = buffer.toString();
          final nl = text.indexOf('\n');
          if (nl == -1) return;
          final line = text.substring(0, nl).trim();
          sub.cancel();
          try {
            final msg = jsonDecode(line) as Map<String, dynamic>;
            completer.complete(msg['accepted'] == true);
          } catch (_) {
            completer.complete(false);
          }
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete(false);
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(false);
        },
      );

      final accepted = await completer.future.timeout(
        const Duration(seconds: 45),
        onTimeout: () => false,
      );
      if (accepted) {
        _ownedSockets.remove(socket);
        return socket;
      }
      socket.destroy();
      return null;
    } catch (_) {
      socket?.destroy();
      return null;
    }
  }

  /// Replies to an incoming [event] with Accept or Decline.
  Future<void> respondChallenge(
    LanChallengeEvent event, {
    required bool accept,
  }) async {
    try {
      event.socket.write(
        '${jsonEncode({'type': 'response', 'accepted': accept})}\n',
      );
      await event.socket.flush();
      if (!accept) {
        event.socket.destroy();
      } else {
        _ownedSockets.remove(event.socket);
      }
    } catch (_) {
      event.socket.destroy();
    }
  }

  /// Find an active peer on the LAN by its 4-digit code.
  LanPeer? findByCode(String code) {
    final trimmed = code.trim();
    for (final p in _peerMap.values) {
      if (p.code == trimmed) return p;
    }
    return null;
  }

  Future<void> stop() async {
    _beaconTimer?.cancel();
    _beaconTimer = null;
    _pruneTimer?.cancel();
    _pruneTimer = null;
    _udp?.close();
    _udp = null;
    await _tcpServer?.close();
    _tcpServer = null;
    for (final s in _ownedSockets) {
      s.destroy();
    }
    _ownedSockets.clear();
    _peerMap.clear();
    peers.value = const [];
    running.value = false;
  }

  void dispose() {
    unawaited(stop());
    _incomingChallenges.close();
    peers.dispose();
    running.dispose();
    error.dispose();
  }
}
