// lib/services/triage_service.dart
//
// Triage boundary. The UI only knows [TriageService]. Today: deterministic,
// instant, offline rules. Later: plug a local quantized LLM in through the
// [TriageFallback] hook (or write a new TriageService) without touching the UI.

import 'dart:async';

enum TriagePriority { red, yellow, green }

extension TriagePriorityX on TriagePriority {
  String get label {
    switch (this) {
      case TriagePriority.red:
        return 'RED · IMMEDIATE';
      case TriagePriority.yellow:
        return 'YELLOW · URGENT';
      case TriagePriority.green:
        return 'GREEN · MINOR';
    }
  }
}

class TriageResult {
  const TriageResult({
    required this.topic,
    required this.priority,
    required this.steps,
    this.evacuate = false,
    this.engine = 'rules',
    this.note,
  });

  final String topic;
  final TriagePriority priority;
  final List<String> steps;
  final bool evacuate;
  final String engine;
  final String? note;

  static const String disclaimer =
      'Prototype first-aid guidance, not a medical device. Call 112 (India) or '
      'local emergency services as soon as any network is available.';
}

abstract class TriageService {
  String get engineName;

  /// [context] is free-form (for example {'peers': 3, 'queued': 1}).
  Future<TriageResult> askOfflineTriage(
    String prompt, [
    Map<String, dynamic> context = const <String, dynamic>{},
  ]);
}

/// Future hook: return a [TriageResult] from a local LLM / API, or null to use
/// the generic safe answer.
typedef TriageFallback = Future<TriageResult?> Function(
  String prompt,
  Map<String, dynamic> context,
);

class _Rule {
  const _Rule({
    required this.topic,
    required this.priority,
    required this.keywords,
    required this.steps,
    this.evacuate = false,
  });

  final String topic;
  final TriagePriority priority;
  final List<String> keywords;
  final List<String> steps;
  final bool evacuate;

  bool matches(String lowerText) => keywords.any(lowerText.contains);
}

class RuleBasedTriageService implements TriageService {
  RuleBasedTriageService({this.fallback});

  final TriageFallback? fallback;

  @override
  String get engineName => 'Rule-based · offline · deterministic';

  // Order matters: life threats first.
  static const List<_Rule> _rules = <_Rule>[
    _Rule(
      topic: 'Not breathing / unresponsive',
      priority: TriagePriority.red,
      keywords: <String>[
        'not breathing',
        'no breathing',
        'stopped breathing',
        'unconscious',
        'unresponsive',
        'no pulse',
        'cpr',
        'cardiac',
      ],
      steps: <String>[
        'Check the scene is safe, then tap the person and shout. No response?',
        'Send SOS now (or ask someone nearby to) and lay the person on a firm, flat surface.',
        'Not breathing normally: start chest compressions. Heel of hand on the centre of the chest, push hard and fast (about 100–120 per minute, 5–6 cm deep for adults).',
        'If trained: 30 compressions, then 2 rescue breaths. Otherwise keep pressing without stopping until help arrives.',
        'Breathing but unresponsive: roll them onto their side (recovery position) and keep checking their breathing.',
      ],
    ),
    _Rule(
      topic: 'Severe bleeding',
      priority: TriagePriority.red,
      keywords: <String>[
        'bleed',
        'blood',
        'wound',
        'gash',
        'laceration',
        'hemorrhage',
        'haemorrhage',
        'stab',
      ],
      steps: <String>[
        'Press firmly and directly on the wound with a clean cloth or clothing. Do not lift it to check.',
        'If blood soaks through, add more cloth on top and keep pressing for at least 10 minutes.',
        'Raise the injured limb above heart level if you do not suspect a broken bone.',
        'Life-threatening limb bleeding that will not stop: tie a tourniquet (belt or cloth strip) 5–7 cm above the wound, tighten until bleeding stops, note the time, never loosen it.',
        'Keep the person warm and lying down. Watch for pale, cold, sweaty skin or confusion (shock).',
        'Send SOS with severity CRITICAL.',
      ],
    ),
    _Rule(
      topic: 'Burn injury',
      priority: TriagePriority.yellow,
      keywords: <String>['burn', 'scald'],
      steps: <String>[
        'Cool the burn under cool running water for about 20 minutes. No ice.',
        'Remove rings, watches and loose clothing near the burn, unless stuck to the skin.',
        'Cover loosely with a clean, non-fluffy cloth or cling film.',
        'Do not pop blisters. Do not apply butter, toothpaste or ointments.',
        'Burn bigger than the person\'s palm, or on face, hands, joints or genitals, or from chemicals or electricity: treat as urgent and send SOS.',
      ],
    ),
    _Rule(
      topic: 'Suspected fracture',
      priority: TriagePriority.yellow,
      keywords: <String>[
        'fractur',
        'broken',
        'bone',
        'splint',
        'dislocat',
        'sprain',
      ],
      steps: <String>[
        'Do not move the person unless they are in danger. Do not try to straighten the limb.',
        'Immobilise the joint above and below the injury with a stick, board or rolled newspaper, padded with cloth.',
        'After splinting, check fingers or toes: warm, normal colour, can feel touch.',
        'Cold pack wrapped in cloth for about 20 minutes to reduce swelling.',
        'Bone visible: cover with a clean dressing, do not push it back, control bleeding around it.',
        'Neck or back injury suspected: keep the head and body still and wait for help.',
      ],
    ),
    _Rule(
      topic: 'Evacuation guidance',
      priority: TriagePriority.yellow,
      evacuate: true,
      keywords: <String>[
        'evacuat',
        'flood',
        'earthquake',
        'fire',
        'smoke',
        'cyclone',
        'landslide',
        'tsunami',
        'shelter',
      ],
      steps: <String>[
        'Move away from the hazard first: fire and smoke, rising water, damaged buildings, live wires.',
        'Flood: go to higher ground on foot. About 15 cm of moving water can knock an adult down, so never walk or drive through it.',
        'Earthquake: once shaking stops, leave damaged buildings by the stairs (no lifts) and expect aftershocks.',
        'Fire or smoke: stay low, cover nose and mouth with a wet cloth, feel doors before opening them.',
        'Carry only essentials: water, medicines, ID, phone on power-saver. Travel in a group and tell someone your route.',
        'Keep ZeroNet open so your SOS can hop through nearby phones.',
      ],
    ),
  ];

  @override
  Future<TriageResult> askOfflineTriage(
    String prompt, [
    Map<String, dynamic> context = const <String, dynamic>{},
  ]) async {
    final text = prompt.toLowerCase();
    final hits = _rules.where((r) => r.matches(text)).toList();
    final isolated = context['peers'] == 0;

    if (hits.isNotEmpty) {
      final primary = hits.first;
      final notes = <String>[];
      if (hits.length > 1) {
        final others = hits
            .skip(1)
            .map((r) => r.topic.toLowerCase())
            .join(', ');
        notes.add(
          'Also detected: $others. Handle breathing and bleeding first.',
        );
      }
      if (isolated) {
        notes.add(
          'No peers in range: your SOS is stored and will forward when a peer appears.',
        );
      }
      return TriageResult(
        topic: primary.topic,
        priority: primary.priority,
        steps: primary.steps,
        evacuate: primary.evacuate,
        engine: 'rules',
        note: notes.isEmpty ? null : notes.join(' '),
      );
    }

    final hook = fallback;
    if (hook != null) {
      final r = await hook(prompt, context);
      if (r != null) return r;
    }

    return TriageResult(
      topic: 'Could not classify. Safe default',
      priority: TriagePriority.yellow,
      engine: 'rules (no match)',
      steps: const <String>[
        'Make sure you and the person are safe from further danger.',
        'Check responsiveness and breathing, and control any heavy bleeding.',
        'Keep the person warm, calm and still.',
        'Send an SOS with a short description of what happened.',
        'Try again with a keyword: bleeding, burn, fracture, not breathing, evacuate.',
      ],
      note: isolated
          ? 'No peers in range: your SOS is stored and will forward when a peer appears.'
          : null,
    );
  }
}
