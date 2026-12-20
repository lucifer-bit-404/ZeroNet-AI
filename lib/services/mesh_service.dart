// lib/services/mesh_service.dart
//
// Mesh boundary. The UI only knows [MeshService]. Swap [MockMeshService] for a
// real BLE / Wi-Fi Direct implementation without touching any screen.

import 'dart:async';
import 'dart:math';

import '../models/sos_packet.dart';

enum MeshEventType {
  peerJoined,
  peerLeft,
  sosSent,
  sosQueued,
  hopRelayed,
  sosDelivered,
  sosReceived,
  duplicateDropped,
  info,
}

/// One line of the hop log.
class MeshEvent {
  MeshEvent({
    required this.type,
    required this.text,
    this.packetId,
    this.hops,
    this.ttl,
    this.rssi,
    DateTime? time,
  }) : time = time ?? DateTime.now();

  final MeshEventType type;
  final String text;
  final String? packetId;
  final int? hops;
  final int? ttl;
  final int? rssi;
  final DateTime time;
}

abstract class MeshService {
  Future<void> start();
  Future<void> stop();

  /// Broadcast an SOS into the mesh. Returns the packet that was created.
  Future<SosPacket> sendSos({
    required String sender,
    required SosSeverity severity,
    required String message,
    int ttl = 8,
  });

  /// SOS packets from OTHER nodes that reached this phone.
  Stream<SosPacket> get incomingPackets;

  /// Live number of peers in range.
  Stream<int> get peerCount;
  int get currentPeers;

  /// Hop log: peers joining/leaving, relays, deliveries, queueing.
  Stream<MeshEvent> get events;

  // Demo hooks. Real services keep the defaults (extend this class to inherit).
  bool get supportsSimulation => false;
  void simulateIncomingSos() {}
  void simulateDeadZone(bool enabled) {}

  void dispose() {}
}

class _Peer {
  const _Peer(this.name, this.rssi);
  final String name;
  final int rssi;
}

/// Simulated nearby nodes, hop relay, RSSI and store-and-forward queue.
/// Deterministic: same seed, same demo.
class MockMeshService implements MeshService {
  MockMeshService({
    this.nodeId = 'NODE-A1',
    this.channelId = 'zeronet-mesh-v1',
    int seed = 7,
  }) : _rng = Random(seed);

  final String nodeId;
  final String channelId;
  final Random _rng;

  static const List<_Peer> _allPeers = <_Peer>[
    _Peer('Asha', -58),
    _Peer('Rahul', -64),
    _Peer('Imran', -71),
    _Peer('Meera', -77),
    _Peer('Dev', -83),
  ];
  static const List<String> _remoteSenders = <String>['Kavya', 'Rohit', 'Sana'];
  static const List<String> _remoteMessages = <String>[
    'Trapped under debris, can hear voices',
    'Elderly person needs insulin and water',
    'Flooded street, 4 people on a rooftop',
  ];

  final StreamController<SosPacket> _incoming =
      StreamController<SosPacket>.broadcast();
  final StreamController<int> _peerCtl = StreamController<int>.broadcast();
  final StreamController<MeshEvent> _eventCtl =
      StreamController<MeshEvent>.broadcast();

  final Set<String> _active = <String>{};
  final List<SosPacket> _storeAndForward = <SosPacket>[];
  final List<Timer> _timers = <Timer>[];
  Timer? _churn;
  bool _running = false;
  bool _deadZone = false;
  int _seq = 0;
  int _remoteSeq = 0;

  @override
  Stream<SosPacket> get incomingPackets => _incoming.stream;

  @override
  Stream<int> get peerCount => _peerCtl.stream;

  @override
  Stream<MeshEvent> get events => _eventCtl.stream;

  @override
  int get currentPeers => _deadZone ? 0 : _active.length;

  @override
  bool get supportsSimulation => true;

  @override
  Future<void> start() async {
    if (_running) return;
    _running = true;
    _emit(
      MeshEvent(
        type: MeshEventType.info,
        text: 'Mesh started on "$channelId" (simulated BLE + Wi-Fi Direct)',
      ),
    );
    // Peers "walk into range" one by one so the count visibly climbs.
    for (var i = 0; i < 3; i++) {
      final peer = _allPeers[i];
      _later(700 * (i + 1), () => _join(peer));
    }
    // Only the two far peers come and go, so the demo stays stable.
    _churn = Timer.periodic(const Duration(seconds: 7), (_) {
      final peer = _allPeers[3 + _rng.nextInt(2)];
      if (_active.contains(peer.name)) {
        _leave(peer);
      } else {
        _join(peer);
      }
    });
  }

  @override
  Future<void> stop() async {
    _running = false;
    _churn?.cancel();
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _active.clear();
    _emitCount();
  }

  @override
  Future<SosPacket> sendSos({
    required String sender,
    required SosSeverity severity,
    required String message,
    int ttl = 8,
  }) async {
    _seq++;
    final packet = SosPacket(
      id: '$nodeId-${_seq.toString().padLeft(4, '0')}',
      sender: sender,
      severity: severity,
      message: message,
      hops: 0,
      ttl: ttl,
      timestamp: DateTime.now(),
    );
    _emit(
      MeshEvent(
        type: MeshEventType.sosSent,
        text: '${packet.id} broadcast (BLE adv + Wi-Fi Direct) · TTL $ttl',
        packetId: packet.id,
        hops: 0,
        ttl: ttl,
      ),
    );
    if (currentPeers == 0) {
      _storeAndForward.add(packet);
      _emit(
        MeshEvent(
          type: MeshEventType.sosQueued,
          text:
              'No peers in range. ${packet.id} stored, will forward when a peer appears',
          packetId: packet.id,
        ),
      );
    } else {
      _relay(packet);
    }
    return packet;
  }

  @override
  void simulateDeadZone(bool enabled) {
    if (_deadZone == enabled) return;
    _deadZone = enabled;
    _emitCount();
    if (enabled) {
      _emit(
        MeshEvent(
          type: MeshEventType.info,
          text: 'Dead zone ON: all peers out of range',
        ),
      );
    } else {
      _emit(
        MeshEvent(
          type: MeshEventType.info,
          text: 'Dead zone OFF: peers back in range',
        ),
      );
      _flushStored();
    }
  }

  @override
  void simulateIncomingSos() {
    if (!_running) return;
    final route = _activePeers();
    if (route.isEmpty) {
      _emit(
        MeshEvent(
          type: MeshEventType.info,
          text: 'Dead zone: nothing can reach this node',
        ),
      );
      return;
    }
    final via = route[_rng.nextInt(route.length)];
    final hops = 2 + _rng.nextInt(2);
    _remoteSeq++;
    final packet = SosPacket(
      id: 'NODE-C7-${_remoteSeq.toString().padLeft(4, '0')}',
      sender: _remoteSenders[_rng.nextInt(_remoteSenders.length)],
      severity: SosSeverity.values[_rng.nextInt(SosSeverity.values.length)],
      message: _remoteMessages[_rng.nextInt(_remoteMessages.length)],
      hops: hops,
      ttl: 8 - hops,
      timestamp: DateTime.now(),
      via: via.name,
      rssi: via.rssi,
    );
    _later(400, () {
      _pushIncoming(packet);
      _emit(
        MeshEvent(
          type: MeshEventType.sosReceived,
          text:
              '${packet.id} from ${packet.sender} · ${packet.hops} hops · '
              'via ${via.name} · RSSI ${via.rssi} dBm',
          packetId: packet.id,
          hops: packet.hops,
          ttl: packet.ttl,
          rssi: via.rssi,
        ),
      );
    });
    _later(900, () {
      _emit(
        MeshEvent(
          type: MeshEventType.info,
          text: 'Relaying ${packet.id} onward · TTL ${packet.ttl - 1}',
          packetId: packet.id,
        ),
      );
    });
    // Same packet arrives again over a second route: the controller dedups it.
    _later(1600, () => _pushIncoming(packet));
  }

  @override
  void dispose() {
    _running = false;
    _churn?.cancel();
    for (final t in _timers) {
      t.cancel();
    }
    _incoming.close();
    _peerCtl.close();
    _eventCtl.close();
  }

  // ---------------------------------------------------------------------------
  // internals
  // ---------------------------------------------------------------------------

  void _join(_Peer peer) {
    if (!_active.add(peer.name)) return;
    _emit(
      MeshEvent(
        type: MeshEventType.peerJoined,
        text: '${peer.name} joined · RSSI ${peer.rssi} dBm',
        rssi: peer.rssi,
      ),
    );
    _emitCount();
    _flushStored();
  }

  void _leave(_Peer peer) {
    if (!_active.remove(peer.name)) return;
    _emit(
      MeshEvent(type: MeshEventType.peerLeft, text: '${peer.name} left range'),
    );
    _emitCount();
  }

  List<_Peer> _activePeers() {
    if (_deadZone) return <_Peer>[];
    final list = _allPeers
        .where((p) => _active.contains(p.name))
        .toList(growable: true);
    list.sort((a, b) => b.rssi.compareTo(a.rssi)); // strongest signal first
    return list;
  }

  void _relay(SosPacket packet) {
    final route = _activePeers().take(3).toList();
    if (route.isEmpty) {
      _storeAndForward.add(packet);
      return;
    }
    for (var i = 0; i < route.length; i++) {
      final peer = route[i];
      final hop = i + 1;
      final ttlLeft = packet.ttl - hop;
      _later(800 * hop, () {
        _emit(
          MeshEvent(
            type: MeshEventType.hopRelayed,
            text:
                'Hop $hop · ${peer.name} relayed ${packet.id} · '
                'RSSI ${peer.rssi} dBm · TTL $ttlLeft',
            packetId: packet.id,
            hops: hop,
            ttl: ttlLeft,
            rssi: peer.rssi,
          ),
        );
      });
    }
    _later(800 * (route.length + 1), () {
      _emit(
        MeshEvent(
          type: MeshEventType.sosDelivered,
          text:
              '${packet.id} delivered to Responder Station after '
              '${route.length} hops (sealed)',
          packetId: packet.id,
          hops: route.length,
          ttl: packet.ttl - route.length,
        ),
      );
    });
  }

  void _flushStored() {
    if (_storeAndForward.isEmpty || currentPeers == 0) return;
    final stored = List<SosPacket>.from(_storeAndForward);
    _storeAndForward.clear();
    _emit(
      MeshEvent(
        type: MeshEventType.info,
        text: 'Peer in range: forwarding ${stored.length} stored packet(s)',
      ),
    );
    for (final p in stored) {
      _relay(p);
    }
  }

  void _later(int ms, void Function() fn) {
    _timers.add(
      Timer(Duration(milliseconds: ms), () {
        if (_running) fn();
      }),
    );
  }

  void _pushIncoming(SosPacket p) {
    if (!_incoming.isClosed) _incoming.add(p);
  }

  void _emit(MeshEvent e) {
    if (!_eventCtl.isClosed) _eventCtl.add(e);
  }

  void _emitCount() {
    if (!_peerCtl.isClosed) _peerCtl.add(currentPeers);
  }
}
