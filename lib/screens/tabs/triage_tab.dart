// lib/screens/tabs/triage_tab.dart
import 'dart:async';
import 'package:flutter/material.dart';

import '../../controllers/zero_net_controller.dart';
import '../../core/theme.dart';
import '../widgets/zn_widgets.dart';

class TriageTab extends StatefulWidget {
  const TriageTab({super.key, required this.controller});
  final ZeroNetController controller;

  @override
  State<TriageTab> createState() => _TriageTabState();
}

class _TriageTabState extends State<TriageTab> {
  final TextEditingController _input = TextEditingController();

  static const List<String> _chips = <String>[
    'Heavy bleeding',
    'Burn injury',
    'Suspected fracture',
    'Not breathing',
    'Need to evacuate',
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit(String text) {
    unawaited(widget.controller.ask(text));
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final msgs = c.chat;
        final extra = c.thinking ? 1 : 0;
        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    for (final t in _chips)
                      ActionChip(label: Text(t), onPressed: () => _submit(t)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Engine: ${c.triage.engineName}', style: ZnTheme.mono),
              ),
            ),
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: msgs.length + extra,
                itemBuilder: (context, i) {
                  if (c.thinking && i == 0) {
                    return const ZnTextBubble(
                      text: 'Thinking…',
                      fromUser: false,
                    );
                  }
                  final m = msgs[msgs.length - 1 - (i - extra)];
                  if (m.fromUser) {
                    return ZnTextBubble(text: m.text ?? '', fromUser: true);
                  }
                  final r = m.result;
                  if (r != null) return ZnTriageCard(result: r);
                  return ZnTextBubble(text: m.text ?? '', fromUser: false);
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _input,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _submit,
                        decoration: const InputDecoration(
                          hintText: 'Describe the emergency…',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => _submit(_input.text),
                      icon: const Icon(Icons.send),
                      color: ZnColors.cyan,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
