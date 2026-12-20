// lib/screens/tabs/node_tab.dart
import 'package:flutter/material.dart';

import '../../controllers/zero_net_controller.dart';
import '../../core/endpoints.dart';
import '../../core/theme.dart';
import '../widgets/zn_widgets.dart';

class NodeTab extends StatelessWidget {
  const NodeTab({super.key, required this.controller});
  final ZeroNetController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const ZnSectionTitle('THIS NODE'),
            ZnPanel(
              child: Column(
                children: <Widget>[
                  ZnKeyValue('Node ID', c.nodeId),
                  ZnKeyValue('Label', c.nodeLabel),
                  ZnKeyValue('Role', 'relay + gateway (demo)'),
                  ZnKeyValue('Peers / queue', '${c.peers} / ${c.pending}'),
                ],
              ),
            ),
            const ZnSectionTitle('SERVICES'),
            ZnPanel(
              child: Column(
                children: <Widget>[
                  ZnStatusRow(
                    name: 'MeshService',
                    impl: c.mesh.runtimeType.toString(),
                    mock: Endpoints.useMockMesh,
                  ),
                  ZnStatusRow(
                    name: 'TriageService',
                    impl: c.triage.runtimeType.toString(),
                    mock: Endpoints.useMockTriage,
                  ),
                  ZnStatusRow(
                    name: 'SyncService',
                    impl: c.sync.runtimeType.toString(),
                    mock: !c.sync.liveMode,
                  ),
                ],
              ),
            ),
            const ZnSectionTitle('OPEN ENDPOINTS (PLACEHOLDERS)'),
            ZnPanel(
              child: Column(
                children: const <Widget>[
                  ZnKeyValue(
                    'Command center',
                    Endpoints.sosBatchUrl,
                    mono: true,
                  ),
                  ZnKeyValue('Webhook', Endpoints.webhookUrl, mono: true),
                  ZnKeyValue('MQTT broker', Endpoints.mqttBrokerUrl, mono: true),
                  ZnKeyValue('MQTT topic', Endpoints.mqttSosTopic, mono: true),
                  ZnKeyValue(
                    'Mesh channel',
                    Endpoints.meshChannelId,
                    mono: true,
                  ),
                  ZnKeyValue(
                    'BLE service',
                    Endpoints.bleServiceUuid,
                    mono: true,
                  ),
                  ZnKeyValue('Default TTL', '${Endpoints.defaultTtl} hops'),
                ],
              ),
            ),
            ZnPanel(
              borderColor: ZnColors.cyan,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: c.sync.liveMode,
                    onChanged: c.setLiveSync,
                    title: const Text('Open endpoint (live HTTP POST)'),
                    subtitle: const Text(
                      'Off = simulated upload. On = real POST to the command-center '
                      'URL. Fails safely while offline and keeps the queue.',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: c.syncing
                          ? null
                          : () async {
                              final msg = await c.simulateSync();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(msg)));
                            },
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: Text(
                        c.syncing
                            ? 'Syncing…'
                            : 'Simulate Sync (internet returned)',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: ZnColors.cyan,
                        foregroundColor: ZnColors.bg,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: c.clearLogs,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Clear logs & queue'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Last sync: ${c.lastSyncMessage}', style: ZnTheme.mono),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
