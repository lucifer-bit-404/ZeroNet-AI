// lib/controllers/zero_net_controller.dart
import 'dart:async';
import 'package:flutter/material.dart';

import '../core/endpoints.dart';
import '../models/sos_packet.dart';
import '../services/mesh_service.dart';
import '../services/sync_service.dart';
import '../services/triage_service.dart';

class ChatMessage {
  const ChatMessage({required this.fromUser, this.text, this.result});
  final bool fromUser;
  final String? text;
  final TriageResult? result;
}

class ZeroNetController extends ChangeNotifier {
  ZeroNetController({
    required this.mesh,
    required this.triage,
    required this.sync,
    this.nodeId = Endpoints.nodeId,
    this.nodeLabel = Endpoints.nodeLabel,
  });

  final MeshService mesh;
  final TriageService triage;
  final SyncService sync;
  final String nodeId;
  final String nodeLabel;

  int peers = 0;
  int pending = 0;
  bool deadZone = false;
  bool syncing = false;
  bool thinking = false;
  String lastSyncMessage = 'No sync yet. Packets wait in the offline queue.';

  final List<MeshEvent> hopLog = <MeshEvent>[];
  final List<SosPacket> packets = <SosPacket>[];
  final List<ChatMessage> chat = <ChatMessage>[
    const ChatMessage(
      fromUser: false,
      text:
          'Offline copilot ready. Tap a quick chip or describe the emergency. '
          'No internet needed.',
    ),
  ];

  final List<StreamSubscription<dynamic>> _subs =
      <StreamSubscription<dynamic>>[];
  bool _disposed = false;

  Future<void> init() async {
    _subs.add(
      mesh.peerCount.listen((n) {
        peers = n;
        _notify();
      }),
    );
    _subs.add(mesh.events.listen(_onEvent));
    _subs.add(mesh.incomingPackets.listen(_onIncoming));
    _subs.add(
      sync.pendingChanges.listen((n) {
        pending = n;
        _notify();
      }),
    );
    await mesh.start();
    peers = mesh.currentPeers;
    pending = sync.pendingCount;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _updatePacket(String id, SosPacket Function(SosPacket) change) {
    final i = packets.indexWhere((p) => p.id == id);
    if (i >= 0) packets[i] = change(packets[i]);
  }

  void _onEvent(MeshEvent e) {
    hopLog.insert(0, e);
    if (hopLog.length > 60) hopLog.removeLast();
    final id = e.packetId;
    if (e.type == MeshEventType.hopRelayed && id != null) {
      _updatePacket(
        id,
        (p) => p.copyWith(hops: e.hops, ttl: e.ttl, rssi: e.rssi),
      );
    }
    _notify();
  }

  void _onIncoming(SosPacket p) {
    if (packets.any((x) => x.id == p.id)) {
      hopLog.insert(
        0,
        MeshEvent(
          type: MeshEventType.duplicateDropped,
          text: 'Duplicate ${p.id} dropped (dedup by message ID)',
          packetId: p.id,
        ),
      );
    } else {
      packets.insert(0, p);
      sync.enqueue(p);
    }
    _notify();
  }

  Future<void> sendSos(SosSeverity severity, String message) async {
    final text = message.trim().isEmpty
        ? 'SOS: need help at my location'
        : message.trim();
    final p = await mesh.sendSos(
      sender: nodeLabel,
      severity: severity,
      message: text,
      ttl: Endpoints.defaultTtl,
    );
    packets.insert(0, p);
    sync.enqueue(p);
    _notify();
  }

  Future<void> ask(String prompt) async {
    final q = prompt.trim();
    if (q.isEmpty || thinking) return;
    chat.add(ChatMessage(fromUser: true, text: q));
    thinking = true;
    _notify();
    final r = await triage.askOfflineTriage(q, <String, dynamic>{
      'peers': peers,
      'queued': pending,
    });
    chat.add(ChatMessage(fromUser: false, result: r));
    thinking = false;
    _notify();
  }

  Future<String> simulateSync() async {
    if (syncing) return 'Sync already running';
    syncing = true;
    _notify();
    final r = await sync.flushQueue(Endpoints.sosBatchUrl);
    for (final id in r.syncedIds) {
      _updatePacket(id, (p) => p.copyWith(synced: true));
    }
    lastSyncMessage = r.message;
    hopLog.insert(
      0,
      MeshEvent(type: MeshEventType.info, text: 'Sync: ${r.message}'),
    );
    syncing = false;
    _notify();
    return r.message;
  }

  void setLiveSync(bool live) {
    sync.liveMode = live;
    Endpoints.useMockSync = !live;
    _notify();
  }

  void toggleDeadZone() {
    deadZone = !deadZone;
    mesh.simulateDeadZone(deadZone);
    _notify();
  }

  void clearLogs() {
    hopLog.clear();
    packets.clear();
    sync.clear();
    if (chat.length > 1) chat.removeRange(1, chat.length);
    lastSyncMessage = 'Logs cleared.';
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    mesh.stop();
    mesh.dispose();
    super.dispose();
  }
}
