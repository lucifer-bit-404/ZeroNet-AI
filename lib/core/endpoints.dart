// lib/core/endpoints.dart
//
// One place for feature flags and OPEN endpoint placeholders.
// Every URL / topic / ID below is a placeholder: replace later, UI stays untouched.

class Endpoints {
  Endpoints._();

  // ---------------------------------------------------------------------------
  // Feature flags. Flip to false once a real implementation exists and wire it
  // in lib/main.dart.
  // ---------------------------------------------------------------------------
  static bool useMockMesh = true; // MockMeshService -> real BLE / Wi-Fi Direct
  static bool useMockTriage =
      true; // RuleBasedTriageService -> + local LLM hook
  static bool useMockSync = true; // simulated upload -> real HTTP POST

  // ---------------------------------------------------------------------------
  // Mesh (future BLE / Wi-Fi Direct transport)
  // ---------------------------------------------------------------------------
  static const String meshChannelId = 'zeronet-mesh-v1';
  static const String bleServiceUuid = '0000a1b2-0000-1000-8000-00805f9b34fb';
  static const int defaultTtl = 8;

  // ---------------------------------------------------------------------------
  // This node (demo identity)
  // ---------------------------------------------------------------------------
  static const String nodeId = 'NODE-A1';
  static const String nodeLabel = 'Phone A (victim)';

  // ---------------------------------------------------------------------------
  // Command center / responder side (future sync, open REST + webhook contract)
  // ---------------------------------------------------------------------------
  static const String commandCenterBaseUrl =
      'https://command-center.example.org';
  static const String sosBatchPath = '/api/v1/sos/batch';
  static const String sosBatchUrl = '$commandCenterBaseUrl$sosBatchPath';
  static const String webhookUrl = 'https://hooks.example.org/zeronet/sos';
  static const String mqttBrokerUrl = 'mqtts://broker.example.org:8883';
  static const String mqttSosTopic = 'zeronet/v1/sos';
}
