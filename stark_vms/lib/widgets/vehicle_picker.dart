import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/vehicle.dart';
import '../providers/vehicle_providers.dart';
import '../services/vms_data_service.dart';

/// Search on the backend to choose a vehicle (works across paginated fleets).
Future<Vehicle?> pickVehicle(BuildContext context, WidgetRef ref) async {
  final service = VmsDataService(ref.read(dioProvider));
  final controller = TextEditingController();
  List<Vehicle> vehicles = [];
  bool loading = false;
  String? error;
  try {
    return await showDialog<Vehicle>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> load() async {
            setDialogState(() {
              loading = true;
              error = null;
            });
            try {
              final found = await service.searchVehicles(
                search: controller.text,
              );
              if (ctx.mounted) setDialogState(() => vehicles = found);
            } catch (e) {
              if (ctx.mounted) setDialogState(() => error = apiMessage(e));
            } finally {
              if (ctx.mounted) setDialogState(() => loading = false);
            }
          }

          return AlertDialog(
            title: const Text('Choose a vehicle'),
            content: SizedBox(
              width: 430,
              height: 380,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          decoration: const InputDecoration(
                            hintText: 'Plate, brand or model',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Search vehicles',
                        icon: const Icon(Icons.search),
                        onPressed: loading ? null : load,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (loading) const LinearProgressIndicator(),
                  if (error != null)
                    Text(error!, style: const TextStyle(color: Colors.red)),
                  if (vehicles.isEmpty && !loading)
                    const Padding(
                      padding: EdgeInsets.all(10),
                      child: Text(
                        'Search to load vehicles (maximum 100 results).',
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: vehicles.length,
                      itemBuilder: (ctx, i) {
                        final v = vehicles[i];
                        return ListTile(
                          title: Text(v.vehicleNumber),
                          subtitle: Text('${v.brand} ${v.model}'),
                          onTap: () => Navigator.pop(ctx, v),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      ),
    );
  } finally {
    controller.dispose();
  }
}
