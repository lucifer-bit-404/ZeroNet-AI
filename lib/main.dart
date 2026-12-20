// lib/main.dart
//
// Wiring only. To go from prototype to real:
//   1. write RealMeshService implements MeshService   -> set Endpoints.useMockMesh = false
//   2. write LocalLlmTriage / pass TriageFallback      -> set Endpoints.useMockTriage = false
//   3. point Endpoints.sosBatchUrl at the command center -> flip "Open endpoint" in the Node tab
// No API keys are needed to run this prototype.

import 'package:flutter/material.dart';

import 'controllers/zero_net_controller.dart';
import 'core/endpoints.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'services/mesh_service.dart';
import 'services/sync_service.dart';
import 'services/triage_service.dart';

MeshService buildMeshService() {
  if (Endpoints.useMockMesh) {
    return MockMeshService(
      nodeId: Endpoints.nodeId,
      channelId: Endpoints.meshChannelId,
    );
  }
  throw UnimplementedError(
    'Plug your real BLE / Wi-Fi Direct MeshService in lib/main.dart',
  );
}

TriageService buildTriageService() {
  // Later: RuleBasedTriageService(fallback: (prompt, ctx) async => myLocalLlm(prompt));
  return RuleBasedTriageService();
}

SyncService buildSyncService() {
  return StubSyncService(
    nodeId: Endpoints.nodeId,
    apiKey: null, // set a real key when the command center exists
    liveMode: !Endpoints.useMockSync,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = ZeroNetController(
    mesh: buildMeshService(),
    triage: buildTriageService(),
    sync: buildSyncService(),
  );
  await controller.init();
  runApp(ZeroNetApp(controller: controller));
}

class ZeroNetApp extends StatelessWidget {
  const ZeroNetApp({super.key, required this.controller});
  final ZeroNetController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ZeroNet AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: ZnColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: ZnColors.cyan,
          secondary: ZnColors.amber,
          surface: ZnColors.panel,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: ZnColors.bg,
          foregroundColor: ZnColors.text,
          elevation: 0,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: ZnColors.panel,
          indicatorColor: ZnColors.cyanDim,
        ),
      ),
      home: HomeShell(controller: controller),
    );
  }
}
