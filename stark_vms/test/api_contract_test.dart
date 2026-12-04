import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stark_vms/models/vehicle.dart';
import 'package:stark_vms/network/vehicle_api.dart';
import 'package:stark_vms/repositories/vehicle_repository.dart';
import 'package:stark_vms/services/vms_data_service.dart';

void main() {
  test(
    'generated REST client transmits filters, sort and pagination',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:9001/api'));
      late RequestOptions captured;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured = options;
            handler.resolve(
              Response(
                requestOptions: options,
                data: {'content': [], 'hasNext': false, 'totalElements': 0},
              ),
            );
          },
        ),
      );
      await VehicleRepository(VehicleApi(dio)).getVehicles(
        page: 2,
        size: 5,
        search: 'Toyota',
        status: 'ACTIVE',
        expiry: 'EXPIRED',
        sortBy: 'brand',
        direction: 'asc',
      );
      expect(captured.queryParameters, {
        'page': 2,
        'size': 5,
        'search': 'Toyota',
        'status': 'ACTIVE',
        'expiry': 'EXPIRED',
        'sortBy': 'brand',
        'direction': 'asc',
      });
    },
  );

  test('every required status round-trips through JSON', () {
    expect(VehicleStatus.values.map((s) => s.name), [
      'active',
      'maintenance',
      'inactive',
    ]);
    for (final status in VehicleStatus.values) {
      final v = Vehicle(
        vehicleNumber: 'TEST',
        vehicleType: VehicleType.car,
        brand: 'Toyota',
        model: 'Corolla',
        fuelType: FuelType.petrol,
        status: status,
      );
      expect(Vehicle.fromJson(v.toJson()).status, status);
    }
  });

  test(
    'tax token and fitness uploads preserve document type and expiry',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:9001/api'));
      final captured = <FormData>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured.add(options.data as FormData);
            handler.resolve(
              Response(
                requestOptions: options,
                data: {'id': 1},
                statusCode: 201,
              ),
            );
          },
        ),
      );
      for (final type in ['TAX_TOKEN', 'FITNESS_CERTIFICATE']) {
        await VmsDataService(dio).uploadDocument(
          vehicleId: 1,
          type: type,
          filename: 'document.pdf',
          bytes: [37, 80, 68, 70],
          expiresAt: '2030-12-31',
        );
      }
      expect(Map.fromEntries(captured[0].fields)['type'], 'TAX_TOKEN');
      expect(
        Map.fromEntries(captured[1].fields)['type'],
        'FITNESS_CERTIFICATE',
      );
      expect(Map.fromEntries(captured[1].fields)['expiresAt'], '2030-12-31');
      expect(
        captured[1].files.single.value.contentType.toString(),
        'application/pdf',
      );
    },
  );
}
