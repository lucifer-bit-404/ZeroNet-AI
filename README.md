# ZeroNet AI: offline-first crisis mesh copilot (hackathon prototype)

Everything lives inside this one folder. No API keys, no extra packages.

## Folder layout

```
zeronet_ai/
├── README.md                      <- this file (setup + demo script)
├── pubspec.yaml
└── lib/
    ├── main.dart                  <- wires the 3 services, runs the app
    ├── core/
    │   └── endpoints.dart         <- feature flags + open endpoint placeholders
    ├── models/
    │   └── sos_packet.dart        <- immutable SOS packet
    ├── services/
    │   ├── mesh_service.dart      <- MeshService + MockMeshService
    │   ├── triage_service.dart    <- TriageService + RuleBasedTriageService
    │   └── sync_service.dart      <- SyncService + StubSyncService (open REST contract)
    └── screens/
        └── home_shell.dart        <- 3-tab UI + ZeroNetController
```

## Run it (Flutter 3.10+ / Dart 3)

1. `flutter create zeronet_ai`
2. Copy this folder's `lib/` over the new project's `lib/` (replace `main.dart`).
3. Delete `test/widget_test.dart` (it points at the default `MyApp`).
4. `flutter run`

## Swap points (UI never changes)

| Today (mock)             | Later (real)                         | Where                        |
|--------------------------|--------------------------------------|------------------------------|
| MockMeshService          | BLE / Wi-Fi Direct MeshService       | `main.dart` + `useMockMesh`  |
| RuleBasedTriageService   | + local quantized LLM via `fallback` | `main.dart` + `useMockTriage`|
| StubSyncService (sim)    | real POST to command center          | Node tab switch / `useMockSync` |

Live sync needs the INTERNET permission in the Android release manifest
(debug builds already have it).

## 30-second judge demo

1. **0-5s**: Phone in airplane mode. Show peers climbing 1, 2, 3 and the OFFLINE / MOCK MESH pills. "No SIM, no internet."
2. **5-13s**: Select CRITICAL, tap SEND SOS. Hop log shows Hop 1, 2, 3, delivered. Hop bar fills, OFFLINE QUEUE becomes 1.
3. **13-19s**: Dead zone ON, send SOS (stored). Dead zone OFF, it forwards by itself. Optional: tap Incoming SOS to show duplicate dedup.
4. **19-24s**: AI Triage tab, tap "Heavy bleeding". Instant RED card, no internet.
5. **24-30s**: Node tab, tap Simulate Sync. Queue goes to 0, packets turn "synced". Point at the endpoint list: "Real BLE, local LLM and command center plug in here, UI untouched."

## Note

Triage text is standard first-aid guidance for a prototype, not a medical device.
