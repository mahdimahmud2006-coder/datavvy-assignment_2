import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/vehicle.dart';
import '../providers/vehicle_providers.dart';
import '../services/vms_data_service.dart';

/// Search on the backend to choose a vehicle (works across paginated fleets).
Future<Vehicle?> pickVehicle(BuildContext context, WidgetRef ref) {
  return showDialog<Vehicle>(
    context: context,
    builder: (_) =>
        _VehiclePickerDialog(service: VmsDataService(ref.read(dioProvider))),
  );
}

class _VehiclePickerDialog extends StatefulWidget {
  const _VehiclePickerDialog({required this.service});

  final VmsDataService service;

  @override
  State<_VehiclePickerDialog> createState() => _VehiclePickerDialogState();
}

class _VehiclePickerDialogState extends State<_VehiclePickerDialog> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<Vehicle> _vehicles = [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _debounce?.cancel();
    final requestId = ++_requestId;
    final search = _controller.text.trim();
    setState(() {
      _loading = true;
      _error = null;
      _vehicles = [];
    });
    try {
      final found = await widget.service.searchVehicles(search: search);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _vehicles = found;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = apiMessage(e);
        _loading = false;
      });
    }
  }

  void _searchChanged(String _) {
    _debounce?.cancel();
    // Invalidate the previous request immediately, including during debounce.
    ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
      _vehicles = [];
    });
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Choose a vehicle'),
      content: SizedBox(
        width: 430,
        height: 380,
        child: Column(
          children: [
            TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: _searchChanged,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Plate, brand or model',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Search vehicles',
                  icon: const Icon(Icons.search),
                  onPressed: _load,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Results update as you type (up to 100 vehicles).'),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            if (_vehicles.isEmpty && !_loading && _error == null)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  _controller.text.trim().isEmpty
                      ? 'No vehicles available. Add a vehicle in Fleet first.'
                      : 'No vehicles match "${_controller.text.trim()}". Try part of the plate, brand or model.',
                ),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: _vehicles.length,
                itemBuilder: (context, i) {
                  final vehicle = _vehicles[i];
                  return ListTile(
                    title: Text(vehicle.vehicleNumber),
                    subtitle: Text('${vehicle.brand} ${vehicle.model}'),
                    onTap: () => Navigator.pop(context, vehicle),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
