// lib/screens/tabs/sos_tab.dart
import 'dart:async';
import 'package:flutter/material.dart';

import '../../controllers/zero_net_controller.dart';
import '../../core/endpoints.dart';
import '../../core/theme.dart';
import '../../models/sos_packet.dart';
import '../widgets/zn_widgets.dart';

class SosTab extends StatefulWidget {
  const SosTab({super.key, required this.controller});
  final ZeroNetController controller;

  @override
  State<SosTab> createState() => _SosTabState();
}

class _SosTabState extends State<SosTab> {
  final TextEditingController _msg = TextEditingController(
    text: 'Leg trapped, bleeding. Need rescue.',
  );
  SosSeverity _sev = SosSeverity.critical;

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            ZnPanel(
              borderColor: ZnColors.cyan,
              child: Row(
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${c.peers}',
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w700,
                          color: ZnColors.cyan,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'peers in range',
                        style: TextStyle(color: ZnColors.muted),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      ZnPill(
                        text: Endpoints.useMockMesh ? 'MOCK MESH' : 'LIVE MESH',
                        color: ZnColors.cyan,
                      ),
                      const SizedBox(height: 8),
                      ZnPill(
                        text: 'OFFLINE QUEUE ${c.pending}',
                        color: c.pending > 0 ? ZnColors.amber : ZnColors.muted,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'BLE + Wi-Fi Direct (simulated)',
                        style: ZnTheme.mono,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ZnPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('SEND SOS', style: ZnTheme.label),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: <Widget>[
                      for (final s in SosSeverity.values)
                        ChoiceChip(
                          label: Text(s.label),
                          selected: _sev == s,
                          onSelected: (_) => setState(() => _sev = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _msg,
                    minLines: 1,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Describe the emergency',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => unawaited(c.sendSos(_sev, _msg.text)),
                      icon: const Icon(Icons.warning_amber_rounded),
                      label: const Text('SEND SOS'),
                      style: FilledButton.styleFrom(
                        backgroundColor: ZnColors.amber,
                        foregroundColor: ZnColors.bg,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (c.mesh.supportsSimulation)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: c.mesh.simulateIncomingSos,
                        icon: const Icon(Icons.call_received),
                        label: const Text('Incoming SOS'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: c.toggleDeadZone,
                        icon: Icon(
                          c.deadZone
                              ? Icons.wifi_tethering
                              : Icons.signal_wifi_off,
                        ),
                        label: Text(
                          c.deadZone ? 'Dead zone: ON' : 'Dead zone: OFF',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const ZnSectionTitle('HOP LOG'),
            ZnPanel(
              child: c.hopLog.isEmpty
                  ? const Text(
                      'No mesh activity yet.',
                      style: TextStyle(color: ZnColors.muted),
                    )
                  : Column(
                      children: <Widget>[
                        for (final e in c.hopLog.take(14)) ZnEventRow(event: e),
                      ],
                    ),
            ),
            const ZnSectionTitle('PACKETS'),
            if (c.packets.isEmpty)
              const ZnPanel(
                child: Text(
                  'Send an SOS to see hops and TTL here.',
                  style: TextStyle(color: ZnColors.muted),
                ),
              )
            else
              for (final p in c.packets.take(10)) ZnPacketTile(packet: p),
          ],
        );
      },
    );
  }
}
