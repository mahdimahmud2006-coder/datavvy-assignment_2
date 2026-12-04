import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/vehicle.dart';
import '../models/record_types.dart';
import '../providers/vehicle_providers.dart';
import '../services/vms_data_service.dart';
import '../widgets/vehicle_picker.dart';

enum ToolsMode { maintenance, documents }

class VehicleToolsScreen extends ConsumerStatefulWidget {
  const VehicleToolsScreen({super.key, required this.mode});
  final ToolsMode mode;
  @override
  ConsumerState<VehicleToolsScreen> createState() => _VehicleToolsScreenState();
}

class _VehicleToolsScreenState extends ConsumerState<VehicleToolsScreen> {
  Vehicle? vehicle;
  Future<List<Map<String, dynamic>>>? future;
  VmsDataService get service => VmsDataService(ref.read(dioProvider));
  bool get isMaintenance => widget.mode == ToolsMode.maintenance;
  void refresh() {
    if (vehicle?.id == null) return;
    final id = vehicle!.id!;
    final request = isMaintenance
        ? service.maintenance(id)
        : service.documents(id);
    setState(() {
      future = request;
    });
  }

  void error(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(apiMessage(e))));
  }

  Future<void> choose() async {
    final chosen = await pickVehicle(context, ref);
    if (!mounted || chosen == null) return;
    setState(() => vehicle = chosen);
    refresh();
  }

  Future<void> editMaintenance({Map<String, dynamic>? record}) async {
    if (vehicle?.id == null) return;
    final form = GlobalKey<FormState>();
    final description = TextEditingController(
      text: '${record?['description'] ?? ''}',
    );
    final provider = TextEditingController(
      text: '${record?['provider'] ?? ''}',
    );
    final cost = TextEditingController(text: '${record?['cost'] ?? ''}');
    final odometer = TextEditingController(
      text: '${record?['odometerKm'] ?? ''}',
    );
    final notes = TextEditingController(text: '${record?['notes'] ?? ''}');
    String maintenanceType =
        '${record?['maintenanceType'] ?? 'ROUTINE_SERVICE'}';
    DateTime date =
        DateTime.tryParse('${record?['servicedAt'] ?? ''}') ?? DateTime.now();
    bool saving = false;
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialog) => AlertDialog(
            title: Text(
              record == null
                  ? 'Add maintenance record'
                  : 'Edit maintenance record',
            ),
            content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                child: Form(
                  key: form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: maintenanceType,
                        decoration: const InputDecoration(
                          labelText: 'Maintenance type *',
                        ),
                        items: maintenanceTypes.entries
                            .map(
                              (entry) => DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                            )
                            .toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialog(() => maintenanceType = value);
                                }
                              },
                      ),
                      TextFormField(
                        controller: description,
                        maxLines: 2,
                        maxLength: 1200,
                        decoration: const InputDecoration(
                          labelText: 'Work performed *',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Describe the work performed'
                            : null,
                      ),
                      TextFormField(
                        controller: provider,
                        decoration: const InputDecoration(
                          labelText: 'Service provider',
                        ),
                      ),
                      TextFormField(
                        controller: notes,
                        maxLines: 3,
                        maxLength: 2000,
                        decoration: const InputDecoration(labelText: 'Notes'),
                      ),
                      TextFormField(
                        controller: cost,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Cost (BDT)',
                        ),
                        validator: (v) =>
                            v != null &&
                                v.isNotEmpty &&
                                (double.tryParse(v) == null ||
                                    double.parse(v) < 0)
                            ? 'Enter a valid nonnegative amount'
                            : null,
                      ),
                      TextFormField(
                        controller: odometer,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Odometer (km)',
                        ),
                        validator: (v) =>
                            v != null &&
                                v.isNotEmpty &&
                                (int.tryParse(v) == null || int.parse(v) < 0)
                            ? 'Enter a valid nonnegative whole number'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: date,
                            firstDate: DateTime(1990),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) setDialog(() => date = picked);
                        },
                        icon: const Icon(Icons.today),
                        label: Text('Service date: ${dateString(date)}'),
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
                          await service.saveMaintenance(vehicle!.id!, {
                            'servicedAt': dateString(date),
                            'description': description.text.trim(),
                            'maintenanceType': maintenanceType,
                            'notes': notes.text.trim(),
                            'provider': provider.text.trim(),
                            'cost': cost.text.trim().isEmpty
                                ? null
                                : double.parse(cost.text),
                            'odometerKm': odometer.text.trim().isEmpty
                                ? null
                                : int.parse(odometer.text),
                          }, recordId: (record?['id'] as num?)?.toInt());
                          if (ctx.mounted) Navigator.pop(ctx);
                          refresh();
                        } catch (e) {
                          error(e);
                          if (ctx.mounted) setDialog(() => saving = false);
                        }
                      },
                child: Text(saving ? 'Saving...' : 'Save'),
              ),
            ],
          ),
        ),
      );
    } finally {
      description.dispose();
      provider.dispose();
      cost.dispose();
      odometer.dispose();
      notes.dispose();
    }
  }

  Future<void> uploadDocument() async {
    if (vehicle?.id == null) return;
    final picker = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      withData: true,
    );
    if (picker == null || picker.files.isEmpty || !mounted) return;
    final f = picker.files.first;
    if (f.bytes == null) {
      error('Unable to read the selected file');
      return;
    }
    String type = 'REGISTRATION';
    DateTime? expiry;
    bool saving = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Upload vehicle document'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'File: ${f.name} (${(f.size / 1024).toStringAsFixed(0)} KB)',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Document type'),
                  items: documentTypes.entries
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.key,
                          child: Text(item.value),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialog(() => type = v);
                  },
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: ctx,
                      initialDate: expiry ?? DateTime.now(),
                      firstDate: DateTime(1990),
                      lastDate: DateTime(2100),
                    );
                    if (selected != null) setDialog(() => expiry = selected);
                  },
                  icon: const Icon(Icons.event),
                  label: Text(
                    expiry == null
                        ? 'Set expiry date (optional)'
                        : 'Expires: ${dateString(expiry!)}',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Allowed: PDF, PNG, JPG · Maximum: 10 MB',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
              ],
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
                      setDialog(() => saving = true);
                      try {
                        await service.uploadDocument(
                          vehicleId: vehicle!.id!,
                          type: type,
                          filename: f.name,
                          bytes: f.bytes!,
                          expiresAt: expiry == null
                              ? null
                              : dateString(expiry!),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        refresh();
                      } catch (e) {
                        error(e);
                        if (ctx.mounted) setDialog(() => saving = false);
                      }
                    },
              child: Text(saving ? 'Uploading...' : 'Upload'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> deleteRecord(Map<String, dynamic> item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete record?'),
        content: const Text('This action cannot be undone.'),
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
      if (isMaintenance) {
        await service.deleteMaintenance((item['id'] as num).toInt());
      } else {
        await service.deleteDocument((item['id'] as num).toInt());
      }
      refresh();
    } catch (e) {
      error(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = isMaintenance ? 'Maintenance history' : 'Vehicle documents';
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          isMaintenance
              ? 'Record servicing, costs, and mileage for each vehicle.'
              : 'Upload registration, insurance, tax token, fitness certificate, license and photo files. Track their expiration dates.',
          style: const TextStyle(color: Colors.blueGrey),
        ),
        const SizedBox(height: 20),
        Card(
          color: Colors.white,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  vehicle == null
                      ? 'Select a vehicle to get started'
                      : '${vehicle!.vehicleNumber} · ${vehicle!.brand} ${vehicle!.model}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: choose,
                      icon: const Icon(Icons.search),
                      label: Text(
                        vehicle == null ? 'Choose vehicle' : 'Change vehicle',
                      ),
                    ),
                    if (vehicle != null)
                      IconButton(
                        tooltip: 'Refresh',
                        onPressed: refresh,
                        icon: const Icon(Icons.refresh),
                      ),
                    if (vehicle != null)
                      FilledButton.icon(
                        onPressed: isMaintenance
                            ? () => editMaintenance()
                            : uploadDocument,
                        icon: const Icon(Icons.add),
                        label: Text(
                          isMaintenance ? 'Add service' : 'Upload file',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (vehicle == null)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Use “Choose vehicle” to view the records.'),
            ),
          )
        else
          FutureBuilder<List<Map<String, dynamic>>>(
            future: future,
            builder: (ctx, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Text(
                  apiMessage(snapshot.error!),
                  style: const TextStyle(color: Colors.red),
                );
              }
              final list = snapshot.data ?? [];
              if (list.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      isMaintenance
                          ? 'No maintenance records for this vehicle.'
                          : 'No documents for this vehicle.',
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final item in list)
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 9),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          spacing: 16,
                          runSpacing: 10,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 370,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isMaintenance
                                        ? '${item['description']}'
                                        : '${item['fileName']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  if (isMaintenance) ...[
                                    Text(
                                      'Type: ${maintenanceTypes[item['maintenanceType']] ?? item['maintenanceType'] ?? 'Other'}',
                                    ),
                                    Text(
                                      'Service date: ${showDate(item['servicedAt']?.toString())}',
                                    ),
                                    Text(
                                      'Provider: ${item['provider'] ?? 'Not recorded'} · Cost: ${item['cost'] ?? '—'} BDT',
                                    ),
                                    Text(
                                      'Odometer: ${item['odometerKm'] ?? '—'} km',
                                    ),
                                    if ('${item['notes'] ?? ''}'.isNotEmpty)
                                      Text('Notes: ${item['notes']}'),
                                  ] else ...[
                                    Text(
                                      'Type: ${documentTypes[item['type']] ?? item['type']}',
                                    ),
                                    Text(
                                      'Uploaded: ${showDate(item['uploadedAt']?.toString())}',
                                    ),
                                    _ExpiryLabel(
                                      value: item['expiresAt']?.toString(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Wrap(
                              spacing: 4,
                              children: [
                                if (isMaintenance)
                                  IconButton(
                                    tooltip: 'Edit record',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () =>
                                        editMaintenance(record: item),
                                  )
                                else
                                  TextButton.icon(
                                    icon: const Icon(Icons.download),
                                    label: const Text('Download'),
                                    onPressed: () async {
                                      try {
                                        final ok = await launchUrl(
                                          Uri.parse(
                                            service.documentUrl(
                                              (item['id'] as num).toInt(),
                                            ),
                                          ),
                                          mode: LaunchMode.externalApplication,
                                        );
                                        if (!ok) {
                                          error(
                                            'Could not open the download link',
                                          );
                                        }
                                      } catch (e) {
                                        error(e);
                                      }
                                    },
                                  ),
                                IconButton(
                                  tooltip: 'Delete',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => deleteRecord(item),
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
}

class _ExpiryLabel extends StatelessWidget {
  const _ExpiryLabel({required this.value});
  final String? value;
  @override
  Widget build(BuildContext context) {
    final date = value == null ? null : DateTime.tryParse(value!);
    String state = 'No expiration';
    Color color = Colors.blueGrey;
    if (date != null) {
      final today = DateTime.now();
      final midnight = DateTime(today.year, today.month, today.day);
      if (date.isBefore(midnight)) {
        state = 'Expired';
        color = Colors.red;
      } else if (!date.isAfter(midnight.add(const Duration(days: 30)))) {
        state = 'Expiring soon';
        color = Colors.orange;
      } else {
        state = 'Valid';
        color = Colors.green;
      }
    }
    return Text(
      'Expiry: ${showDate(value)} · $state',
      style: TextStyle(color: color, fontWeight: FontWeight.w600),
    );
  }
}
