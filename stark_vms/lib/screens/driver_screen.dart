import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/vehicle_providers.dart';
import '../services/vms_data_service.dart';
import '../widgets/vehicle_picker.dart';

class DriverScreen extends ConsumerStatefulWidget {
  const DriverScreen({super.key});
  @override
  ConsumerState<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends ConsumerState<DriverScreen> {
  Future<List<Map<String, dynamic>>>? future;
  VmsDataService get service => VmsDataService(ref.read(dioProvider));
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) refresh();
    });
  }

  void refresh() {
    final request = service.drivers();
    setState(() {
      future = request;
    });
  }

  void error(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(apiMessage(e))));
  }

  Future<void> edit({Map<String, dynamic>? driver}) async {
    final form = GlobalKey<FormState>();
    final name = TextEditingController(text: '${driver?['name'] ?? ''}');
    final phone = TextEditingController(text: '${driver?['phone'] ?? ''}');
    final license = TextEditingController(
      text: '${driver?['licenseNumber'] ?? ''}',
    );
    DateTime? expires = DateTime.tryParse(
      '${driver?['licenseExpiresAt'] ?? ''}',
    );
    bool saving = false;
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialog) => AlertDialog(
            title: Text(driver == null ? 'Add driver' : 'Edit driver'),
            content: SizedBox(
              width: 430,
              child: SingleChildScrollView(
                child: Form(
                  key: form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: name,
                        decoration: const InputDecoration(
                          labelText: 'Full name *',
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: phone,
                        decoration: const InputDecoration(labelText: 'Phone *'),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: license,
                        decoration: const InputDecoration(
                          labelText: 'License number *',
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.event),
                        label: Text(
                          expires == null
                              ? 'Set license expiry (optional)'
                              : 'License expiry: ${dateString(expires!)}',
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: expires ?? DateTime.now(),
                            firstDate: DateTime(1990),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) setDialog(() => expires = picked);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        setDialog(() => saving = true);
                        try {
                          await service.saveDriver({
                            'name': name.text.trim(),
                            'phone': phone.text.trim(),
                            'licenseNumber': license.text.trim(),
                            'licenseExpiresAt': expires == null
                                ? null
                                : dateString(expires!),
                          }, id: (driver?['id'] as num?)?.toInt());
                          if (ctx.mounted) Navigator.pop(ctx);
                          refresh();
                        } catch (e) {
                          error(e);
                          if (ctx.mounted) setDialog(() => saving = false);
                        }
                      },
                child: Text(saving ? 'Saving...' : 'Save driver'),
              ),
            ],
          ),
        ),
      );
    } finally {
      name.dispose();
      phone.dispose();
      license.dispose();
    }
  }

  Future<void> assign(Map<String, dynamic> driver) async {
    final vehicle = await pickVehicle(context, ref);
    if (vehicle?.id == null) return;
    try {
      await service.assignDriver((driver['id'] as num).toInt(), vehicle!.id);
      refresh();
    } catch (e) {
      error(e);
    }
  }

  Future<void> unassign(Map<String, dynamic> driver) async {
    try {
      await service.assignDriver((driver['id'] as num).toInt(), null);
      refresh();
    } catch (e) {
      error(e);
    }
  }

  Future<void> delete(Map<String, dynamic> driver) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete driver?'),
        content: Text('Remove ${driver['name']} from the roster?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await service.deleteDriver((driver['id'] as num).toInt());
      refresh();
    } catch (e) {
      error(e);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    'Driver management',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Maintain a driver roster and assign drivers to vehicles.',
                    style: TextStyle(color: Colors.blueGrey),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: refresh,
              tooltip: 'Refresh drivers',
              icon: const Icon(Icons.refresh),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => edit(),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Add driver'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Text(
                apiMessage(snapshot.error!),
                style: const TextStyle(color: Colors.red),
              );
            }
            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(25),
                  child: Text('No drivers yet. Add a driver to begin.'),
                ),
              );
            }
            return Column(
              children: [
                for (final d in items)
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 14,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: 300,
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  child: Icon(Icons.person_outline),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${d['name']}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        '${d['phone']}',
                                        style: const TextStyle(
                                          color: Colors.blueGrey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 260,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('License: ${d['licenseNumber']}'),
                                Text(
                                  'Expiry: ${showDate(d['licenseExpiresAt']?.toString())}',
                                  style: TextStyle(
                                    color:
                                        _expired(
                                          d['licenseExpiresAt']?.toString(),
                                        )
                                        ? Colors.red
                                        : Colors.blueGrey,
                                  ),
                                ),
                                Text(
                                  d['assignedVehicleNumber'] == null
                                      ? 'Unassigned'
                                      : 'Vehicle: ${d['assignedVehicleNumber']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Wrap(
                            spacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: () => assign(d),
                                icon: const Icon(
                                  Icons.directions_car,
                                  size: 18,
                                ),
                                label: Text(
                                  d['assignedVehicleId'] == null
                                      ? 'Assign'
                                      : 'Change',
                                ),
                              ),
                              if (d['assignedVehicleId'] != null)
                                IconButton(
                                  onPressed: () => unassign(d),
                                  tooltip: 'Unassign',
                                  icon: const Icon(Icons.link_off),
                                ),
                              IconButton(
                                onPressed: () => edit(driver: d),
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                onPressed: () => delete(d),
                                tooltip: 'Delete',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  bool _expired(String? value) {
    final d = value == null ? null : DateTime.tryParse(value);
    if (d == null) return false;
    final now = DateTime.now();
    return d.isBefore(DateTime(now.year, now.month, now.day));
  }
}
