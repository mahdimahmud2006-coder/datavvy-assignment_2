import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stark_vms/main.dart';
import 'package:stark_vms/models/page_response.dart';
import 'package:stark_vms/models/vehicle.dart';
import 'package:stark_vms/providers/vehicle_providers.dart';
import 'package:stark_vms/repositories/vehicle_repository.dart';

class _StubVehicleRepository implements VehicleRepository {
  String lastSortBy = 'id';
  String lastDirection = 'desc';
  @override
  Future<PageResponse<Vehicle>> getVehicles({
    int page = 0,
    int size = 10,
    String? search,
    String? status,
    String? expiry,
    String sortBy = 'id',
    String direction = 'desc',
  }) async {
    lastSortBy = sortBy;
    lastDirection = direction;
    return const PageResponse<Vehicle>(
      content: [],
      hasNext: false,
      totalElements: 0,
    );
  }

  @override
  Future<Vehicle> createVehicle(Vehicle vehicle) => throw UnimplementedError();
  @override
  Future<void> deleteVehicle(int id) => throw UnimplementedError();
  @override
  Future<Vehicle> getVehicleById(int id) => throw UnimplementedError();
  @override
  Future<Vehicle> updateVehicle(int id, Vehicle vehicle) =>
      throw UnimplementedError();
}

Future<_StubVehicleRepository> _start(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final repo = _StubVehicleRepository();
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost:9001/api'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final Object data;
        if (options.path == '/dashboard') {
          data = {
            'totalVehicles': 3,
            'active': 1,
            'maintenance': 1,
            'inactive': 1,
            'totalDrivers': 0,
            'assignedDrivers': 0,
            'totalMaintenanceRecords': 1,
            'expiredDocuments': 0,
            'expiringSoonDocuments': 0,
            'maintenanceSummary': {
              'totalCost': 650.75,
              'currentMonthCost': 650.75,
              'currentMonthRecords': 1,
              'servicedVehicles': 1,
              'recordsByType': {'REPAIR': 1},
            },
          };
        } else if (options.path == '/vehicles') {
          data = {
            'content': [
              {
                'id': 1,
                'vehicleNumber': 'TEST-1',
                'vehicleType': 'CAR',
                'brand': 'Toyota',
                'model': 'Corolla',
                'fuelType': 'PETROL',
                'status': 'ACTIVE',
              },
            ],
            'hasNext': false,
            'totalElements': 1,
          };
        } else {
          data = <Map<String, dynamic>>[];
        }
        handler.resolve(Response(requestOptions: options, data: data));
      },
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(dio),
        vehicleRepositoryProvider.overrideWithValue(repo),
      ],
      child: const StarkVmsApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('dashboard renders active count, cost summary and refresh', (
    tester,
  ) async {
    await _start(tester);
    expect(find.text('STARK VMS'), findsOneWidget);
    expect(find.text('Active vehicles'), findsOneWidget);
    expect(find.text('Total service cost: 650.75 BDT'), findsOneWidget);
    expect(find.text('Repair: 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Refresh statistics'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('fleet sort controls send selected field and direction', (
    tester,
  ) async {
    final repo = await _start(tester);
    await tester.tap(find.text('Fleet', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate((w) => w is DropdownButtonFormField<String>),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Brand').last);
    await tester.pumpAndSettle();
    expect(repo.lastSortBy, 'brand');
    await tester.tap(find.byIcon(Icons.arrow_downward));
    await tester.pumpAndSettle();
    expect(repo.lastDirection, 'asc');
  });

  testWidgets('driver refresh and maintenance type and notes form work', (
    tester,
  ) async {
    await _start(tester);
    await tester.tap(find.text('Drivers'));
    await tester.pumpAndSettle();
    expect(find.text('No drivers yet. Add a driver to begin.'), findsOneWidget);
    await tester.tap(find.byTooltip('Refresh drivers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maintenance').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose vehicle'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search vehicles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TEST-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add service'));
    await tester.pumpAndSettle();
    expect(find.text('Maintenance type *'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
