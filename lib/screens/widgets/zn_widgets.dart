// lib/screens/widgets/zn_widgets.dart
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/sos_packet.dart';
import '../../services/mesh_service.dart';
import '../../services/triage_service.dart';

class ZnPanel extends StatelessWidget {
  const ZnPanel({super.key, required this.child, this.borderColor = ZnColors.line});
  final Widget child;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZnColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

class ZnPill extends StatelessWidget {
  const ZnPill({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class ZnSectionTitle extends StatelessWidget {
  const ZnSectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
      child: Text(text, style: ZnTheme.label),
    );
  }
}

class ZnKeyValue extends StatelessWidget {
  const ZnKeyValue(this.k, this.v, {super.key, this.mono = false});
  final String k;
  final String v;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 110,
            child: Text(k, style: const TextStyle(color: ZnColors.muted)),
          ),
          Expanded(
            child: SelectableText(
              v,
              style: mono
                  ? const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: ZnColors.text,
                    )
                  : const TextStyle(color: ZnColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class ZnStatusRow extends StatelessWidget {
  const ZnStatusRow({
    super.key,
    required this.name,
    required this.impl,
    required this.mock,
  });
  final String name;
  final String impl;
  final bool mock;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(impl, style: ZnTheme.mono),
              ],
            ),
          ),
          ZnPill(
            text: mock ? 'MOCK' : 'LIVE',
            color: mock ? ZnColors.amber : ZnColors.green,
          ),
        ],
      ),
    );
  }
}

class ZnEventRow extends StatelessWidget {
  const ZnEventRow({super.key, required this.event});
  final MeshEvent event;

  static String _hms(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  (IconData, Color) _style() {
    switch (event.type) {
      case MeshEventType.peerJoined:
        return (Icons.person_add, ZnColors.cyan);
      case MeshEventType.peerLeft:
        return (Icons.person_remove, ZnColors.muted);
      case MeshEventType.sosSent:
        return (Icons.send, ZnColors.amber);
      case MeshEventType.sosQueued:
        return (Icons.schedule, ZnColors.amber);
      case MeshEventType.hopRelayed:
        return (Icons.swap_horiz, ZnColors.cyan);
      case MeshEventType.sosDelivered:
        return (Icons.check_circle, ZnColors.green);
      case MeshEventType.sosReceived:
        return (Icons.call_received, ZnColors.red);
      case MeshEventType.duplicateDropped:
        return (Icons.content_copy, ZnColors.muted);
      case MeshEventType.info:
        return (Icons.info_outline, ZnColors.muted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _style();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(event.text, style: const TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 8),
          Text(_hms(event.time), style: ZnTheme.mono),
        ],
      ),
    );
  }
}

class ZnPacketTile extends StatelessWidget {
  const ZnPacketTile({super.key, required this.packet});
  final SosPacket packet;

  Color get _sevColor {
    switch (packet.severity) {
      case SosSeverity.minor:
        return ZnColors.green;
      case SosSeverity.urgent:
        return ZnColors.amber;
      case SosSeverity.critical:
        return ZnColors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = packet;
    final total = p.hops + p.ttl;
    final progress = total == 0 ? 0.0 : p.hops / total;
    return ZnPanel(
      borderColor: _sevColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ZnPill(text: p.severity.label, color: _sevColor),
              const SizedBox(width: 8),
              Expanded(child: Text(p.id, style: ZnTheme.mono)),
              Icon(
                p.synced ? Icons.cloud_done_outlined : Icons.schedule,
                size: 16,
                color: p.synced ? ZnColors.green : ZnColors.amber,
              ),
              const SizedBox(width: 4),
              Text(
                p.synced ? 'synced' : 'queued',
                style: TextStyle(
                  fontSize: 12,
                  color: p.synced ? ZnColors.green : ZnColors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('${p.sender}: ${p.message}'),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: ZnColors.line,
                color: ZnColors.cyan,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'HOPS ${p.hops} · TTL ${p.ttl}'
            '${p.via != null ? ' · via ${p.via}' : ''}'
            '${p.rssi != null ? ' · ${p.rssi} dBm' : ''}',
            style: ZnTheme.mono,
          ),
        ],
      ),
    );
  }
}

class ZnTextBubble extends StatelessWidget {
  const ZnTextBubble({super.key, required this.text, required this.fromUser});
  final String text;
  final bool fromUser;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: fromUser ? ZnColors.cyanDim : ZnColors.panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: fromUser ? ZnColors.cyan : ZnColors.line),
        ),
        child: Text(text),
      ),
    );
  }
}

class ZnTriageCard extends StatelessWidget {
  const ZnTriageCard({super.key, required this.result});
  final TriageResult result;

  Color get _color {
    switch (result.priority) {
      case TriagePriority.red:
        return ZnColors.red;
      case TriagePriority.yellow:
        return ZnColors.amber;
      case TriagePriority.green:
        return ZnColors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return ZnPanel(
      borderColor: _color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ZnPill(text: r.priority.label, color: _color),
              if (r.evacuate)
                const ZnPill(text: 'EVACUATE', color: ZnColors.cyan),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            r.topic,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < r.steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${i + 1}.',
                      style: const TextStyle(
                        color: ZnColors.cyan,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(child: Text(r.steps[i])),
                ],
              ),
            ),
          if (r.note != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              r.note!,
              style: const TextStyle(color: ZnColors.amber, fontSize: 13),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            TriageResult.disclaimer,
            style: TextStyle(color: ZnColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text('engine: ${r.engine}', style: ZnTheme.mono),
        ],
      ),
    );
  }
}
