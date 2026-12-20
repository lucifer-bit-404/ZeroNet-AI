// lib/screens/home_shell.dart
import 'package:flutter/material.dart';

import '../controllers/zero_net_controller.dart';
import '../core/theme.dart';
import 'tabs/node_tab.dart';
import 'tabs/sos_tab.dart';
import 'tabs/triage_tab.dart';
import 'widgets/zn_widgets.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});
  final ZeroNetController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ZeroNet AI',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: <Widget>[
          ListenableBuilder(
            listenable: c,
            builder: (context, _) => ZnPill(
              text: c.peers == 0 ? 'NO PEERS' : '${c.peers} PEERS',
              color: c.peers == 0 ? ZnColors.amber : ZnColors.cyan,
            ),
          ),
          const SizedBox(width: 6),
          const ZnPill(text: 'OFFLINE', color: ZnColors.amber),
          const SizedBox(width: 12),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: <Widget>[
          SosTab(controller: c),
          TriageTab(controller: c),
          NodeTab(controller: c),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const <Widget>[
          NavigationDestination(
            icon: Icon(Icons.hub_outlined),
            selectedIcon: Icon(Icons.hub),
            label: 'SOS Mesh',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services),
            label: 'AI Triage',
          ),
          NavigationDestination(
            icon: Icon(Icons.dns_outlined),
            selectedIcon: Icon(Icons.dns),
            label: 'Node',
          ),
        ],
      ),
    );
  }
}
