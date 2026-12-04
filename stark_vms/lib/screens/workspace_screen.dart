import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dashboard_screen.dart';
import 'driver_screen.dart';
import 'vehicle_list_screen.dart';
import 'vehicle_tools_screen.dart';

/// Workspace navigation: keep Assignment 1 intact under the Fleet tab.
class WorkspaceScreen extends ConsumerStatefulWidget {
  const WorkspaceScreen({super.key});
  @override
  ConsumerState<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends ConsumerState<WorkspaceScreen> {
  int selected = 0;
  final labels = const [
    'Dashboard',
    'Fleet',
    'Drivers',
    'Maintenance',
    'Documents',
  ];
  final icons = const [
    Icons.dashboard_outlined,
    Icons.directions_car_outlined,
    Icons.badge_outlined,
    Icons.build_outlined,
    Icons.description_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1080;
    final pages = [
      const DashboardScreen(),
      const VehicleListScreen(),
      const DriverScreen(),
      const VehicleToolsScreen(
        key: ValueKey('maintenance'),
        mode: ToolsMode.maintenance,
      ),
      const VehicleToolsScreen(
        key: ValueKey('documents'),
        mode: ToolsMode.documents,
      ),
    ];
    final navigation = ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STARK VMS',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Fleet operations',
                      style: TextStyle(fontSize: 12, color: Colors.blueGrey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (int i = 0; i < labels.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              leading: Icon(
                icons[i],
                color: selected == i ? Colors.white : const Color(0xFF475569),
              ),
              title: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 14,
                  color: selected == i ? Colors.white : const Color(0xFF334155),
                  fontWeight: selected == i ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              selected: selected == i,
              selectedTileColor: const Color(0xFF0F172A),
              tileColor: selected == i
                  ? const Color(0xFF0F172A)
                  : Colors.transparent,
              onTap: () {
                setState(() => selected = i);
                if (!wide) Navigator.of(context).maybePop();
              },
            ),
          ),
        const Divider(height: 32),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Assignments 1 + 2',
            style: TextStyle(fontSize: 12, color: Colors.blueGrey),
          ),
        ),
      ],
    );
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: wide
          ? null
          : AppBar(
              title: Text(labels[selected]),
              backgroundColor: Colors.white,
            ),
      drawer: wide ? null : Drawer(child: navigation),
      body: Row(
        children: [
          if (wide)
            SizedBox(
              width: 244,
              child: Material(
                color: Colors.white,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: navigation,
                ),
              ),
            ),
          Expanded(child: pages[selected]),
        ],
      ),
    );
  }
}
