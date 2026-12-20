// lib/services/sync_service.dart
//
// Sync boundary: upload queued SOS packets to a command center once ANY
// connectivity returns.
//
// OPEN REST CONTRACT (what the future command-center endpoint must accept)
//   POST {endpointUrl}
//   Headers: Content-Type: application/json   (optional: X-Api-Key: <key>)
//   Body:
//     {
//       "schema": "zeronet.sos.batch/1",
//       "nodeId": "NODE-A1",
//       "sentAt": "2026-12-23T10:15:00.000Z",
//       "packets": [ { id, sender, severity, message, hops, ttl, timestamp, via?, rssi? } ]
//     }
//   Any 2xx response = batch accepted. Anything else = keep packets queued.
//   Duplicates are expected (several phones may upload the same SOS), so the
//   server should dedupe by packet "id".

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/sos_packet.dart';

class SyncResult {
  const SyncResult({
    required this.ok,
    required this.message,
    this.syncedIds = const <String>[],
    this.remaining = 0,
  });

  final bool ok;
  final String message;
  final List<String> syncedIds;
  final int remaining;
}

abstract class SyncService {
  /// false = simulated upload, true = real HTTP POST.
  bool get liveMode;
  set liveMode(bool value);

  int get pendingCount;
  Stream<int> get pendingChanges;

  void enqueue(SosPacket packet);
  Future<SyncResult> flushQueue(String endpointUrl);
  void clear();
}

class StubSyncService implements SyncService {
  StubSyncService({
    this.nodeId = 'NODE-A1',
    this.apiKey,
    this.liveMode = false,
  });

  final String nodeId;
  final String? apiKey;

  @override
  bool liveMode;

  final List<SosPacket> _queue = <SosPacket>[];
  final StreamController<int> _ctl = StreamController<int>.broadcast();
  bool _flushing = false;

  @override
  int get pendingCount => _queue.length;

  @override
  Stream<int> get pendingChanges => _ctl.stream;

  @override
  void enqueue(SosPacket packet) {
    if (_queue.any((p) => p.id == packet.id)) return;
    _queue.add(packet);
    _ctl.add(_queue.length);
  }

  @override
  void clear() {
    _queue.clear();
    _ctl.add(0);
  }

  /// The request body defined by the open contract above.
  Map<String, dynamic> buildRequestBody(List<SosPacket> batch) {
    return <String, dynamic>{
      'schema': 'zeronet.sos.batch/1',
      'nodeId': nodeId,
      'sentAt': DateTime.now().toUtc().toIso8601String(),
      'packets': batch.map((p) => p.toJson()).toList(),
    };
  }

  @override
  Future<SyncResult> flushQueue(String endpointUrl) async {
    if (_queue.isEmpty) {
      return const SyncResult(
        ok: true,
        message: 'Queue empty. Nothing to sync',
      );
    }
    if (_flushing) {
      return SyncResult(
        ok: false,
        message: 'Sync already running',
        remaining: _queue.length,
      );
    }
    _flushing = true;
    try {
      final batch = List<SosPacket>.from(_queue);
      final body = buildRequestBody(batch);
      final accepted = liveMode
          ? await _postJson(endpointUrl, body)
          : await _simulate();
      if (!accepted) {
        return SyncResult(
          ok: false,
          message:
              'Endpoint rejected the batch (non-2xx). ${_queue.length} packet(s) kept in queue',
          remaining: _queue.length,
        );
      }
      final ids = batch.map((p) => p.id).toList();
      _queue.removeWhere((p) => ids.contains(p.id));
      _ctl.add(_queue.length);
      return SyncResult(
        ok: true,
        message: liveMode
            ? 'Uploaded ${ids.length} packet(s) to $endpointUrl'
            : 'Simulated upload of ${ids.length} packet(s). Internet is back',
        syncedIds: ids,
        remaining: _queue.length,
      );
    } catch (e) {
      return SyncResult(
        ok: false,
        message:
            'Upload failed (still offline?). ${_queue.length} packet(s) kept in queue',
        remaining: _queue.length,
      );
    } finally {
      _flushing = false;
    }
  }

  Future<bool> _simulate() async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return true;
  }

  Future<bool> _postJson(String url, Map<String, dynamic> body) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final req = await client
          .postUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 6));
      req.headers.contentType = ContentType.json;
      final key = apiKey;
      if (key != null) {
        req.headers.set('X-Api-Key', key);
      }
      req.add(utf8.encode(jsonEncode(body)));
      final res = await req.close().timeout(const Duration(seconds: 8));
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } finally {
      client.close(force: true);
    }
  }
}
