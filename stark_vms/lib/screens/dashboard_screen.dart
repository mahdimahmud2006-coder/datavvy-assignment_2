import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/vehicle_providers.dart';
import '../services/vms_data_service.dart';
import '../models/record_types.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Future<Map<String, dynamic>>? future;
  void refresh() {
    final request = VmsDataService(ref.read(dioProvider)).dashboard();
    setState(() {
      future = request;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) refresh();
    });
  }

  int number(Map<String, dynamic> data, String name) =>
      (data[name] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: future,
      builder: (context, snapshot) {
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fleet overview',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Live information from your vehicle management database.',
                        style: TextStyle(color: Colors.blueGrey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh statistics',
                  onPressed: refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (snapshot.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (snapshot.hasError)
              _ErrorPanel(
                message: apiMessage(snapshot.error!),
                onRetry: refresh,
              )
            else ...[
              Builder(
                builder: (_) {
                  final stats = snapshot.data!;
                  final total = number(stats, 'totalVehicles');
                  final cards = [
                    (
                      'Total vehicles',
                      total,
                      Icons.directions_car,
                      const Color(0xFF2563EB),
                    ),
                    (
                      'Active vehicles',
                      number(stats, 'active'),
                      Icons.check_circle_outline,
                      const Color(0xFF16A34A),
                    ),
                    (
                      'Inactive vehicles',
                      number(stats, 'inactive'),
                      Icons.pause_circle_outline,
                      const Color(0xFF64748B),
                    ),
                    (
                      'Maintenance',
                      number(stats, 'maintenance'),
                      Icons.build_outlined,
                      const Color(0xFFEA580C),
                    ),
                    (
                      'Registered drivers',
                      number(stats, 'totalDrivers'),
                      Icons.badge_outlined,
                      const Color(0xFF0891B2),
                    ),
                    (
                      'Expiring in 30 days',
                      number(stats, 'expiringSoonDocuments'),
                      Icons.event_outlined,
                      const Color(0xFFD97706),
                    ),
                    (
                      'Expired documents',
                      number(stats, 'expiredDocuments'),
                      Icons.warning_amber_rounded,
                      const Color(0xFFDC2626),
                    ),
                    (
                      'Service records',
                      number(stats, 'totalMaintenanceRecords'),
                      Icons.handyman_outlined,
                      const Color(0xFF334155),
                    ),
                  ];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) => Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          children: [
                            for (final card in cards)
                              SizedBox(
                                width: constraints.maxWidth > 900
                                    ? (constraints.maxWidth - 42) / 4
                                    : constraints.maxWidth > 500
                                    ? (constraints.maxWidth - 14) / 2
                                    : constraints.maxWidth,
                                child: _StatCard(
                                  label: card.$1,
                                  value: card.$2,
                                  icon: card.$3,
                                  color: card.$4,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Card(
                        color: Colors.white,
                        elevation: 0,
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Fleet by status',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 18),
                              for (final pair in [
                                (
                                  'Active',
                                  number(stats, 'active'),
                                  const Color(0xFF16A34A),
                                ),
                                (
                                  'Maintenance',
                                  number(stats, 'maintenance'),
                                  const Color(0xFFEA580C),
                                ),
                                (
                                  'Inactive',
                                  number(stats, 'inactive'),
                                  const Color(0xFF94A3B8),
                                ),
                              ]) ...[
                                Row(
                                  children: [
                                    Expanded(child: Text(pair.$1)),
                                    Text('${pair.$2} vehicles'),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                LinearProgressIndicator(
                                  value: total == 0 ? 0 : pair.$2 / total,
                                  minHeight: 9,
                                  color: pair.$3,
                                  backgroundColor: const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                const SizedBox(height: 19),
                              ],
                              Text(
                                '${number(stats, 'assignedDrivers')} drivers currently assigned to vehicles',
                                style: const TextStyle(color: Colors.blueGrey),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _MaintenancePanel(
                        summary: Map<String, dynamic>.from(
                          (stats['maintenanceSummary'] as Map?) ?? const {},
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class _MaintenancePanel extends StatelessWidget {
  const _MaintenancePanel({required this.summary});
  final Map<String, dynamic> summary;

  String money(String key) =>
      '${((summary[key] as num?) ?? 0).toStringAsFixed(2)} BDT';

  @override
  Widget build(BuildContext context) {
    final byType = (summary['recordsByType'] as Map?) ?? const {};
    return Card(
      color: Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Maintenance summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 30,
              runSpacing: 12,
              children: [
                Text('Total service cost: ${money('totalCost')}'),
                Text('This month: ${money('currentMonthCost')}'),
                Text(
                  'Services this month: ${summary['currentMonthRecords'] ?? 0}',
                ),
                Text('Vehicles serviced: ${summary['servicedVehicles'] ?? 0}'),
              ],
            ),
            const Divider(height: 30),
            const Text(
              'Service records by maintenance type',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                for (final type in maintenanceTypes.entries)
                  Chip(label: Text('${type.value}: ${byType[type.key] ?? 0}')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 16),
          Text(
            '$value',
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 13),
          ),
        ],
      ),
    ),
  );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(message),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}
