import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import '../models/vehicle.dart';

/// Small typed-free API layer for the Assignment 2 modules.
/// Assignment 1 still uses the original Retrofit/Repository architecture.
class VmsDataService {
  VmsDataService(this.dio);
  final Dio dio;

  Future<Map<String, dynamic>> dashboard() async =>
      Map<String, dynamic>.from((await dio.get('/dashboard')).data as Map);

  Future<List<Map<String, dynamic>>> drivers() async => _list('/drivers');

  Future<Map<String, dynamic>> saveDriver(
    Map<String, dynamic> body, {
    int? id,
  }) async {
    final result = id == null
        ? await dio.post('/drivers', data: body)
        : await dio.put('/drivers/$id', data: body);
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<void> deleteDriver(int id) async {
    await dio.delete('/drivers/$id');
  }

  Future<void> assignDriver(int driverId, int? vehicleId) async {
    if (vehicleId == null) {
      await dio.put('/drivers/$driverId/unassign');
    } else {
      await dio.put('/drivers/$driverId/assign/$vehicleId');
    }
  }

  Future<List<Vehicle>> searchVehicles({String search = ''}) async {
    final result = await dio.get(
      '/vehicles',
      queryParameters: {
        'page': 0,
        'size': 100,
        if (search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final items = (result.data as Map)['content'] as List;
    return items
        .map((item) => Vehicle.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<Map<String, dynamic>>> maintenance(int vehicleId) =>
      _list('/vehicles/$vehicleId/maintenance');

  Future<void> saveMaintenance(
    int vehicleId,
    Map<String, dynamic> body, {
    int? recordId,
  }) async {
    if (recordId == null) {
      await dio.post('/vehicles/$vehicleId/maintenance', data: body);
    } else {
      await dio.put('/maintenance/$recordId', data: body);
    }
  }

  Future<void> deleteMaintenance(int id) async {
    await dio.delete('/maintenance/$id');
  }

  Future<List<Map<String, dynamic>>> documents(int vehicleId) =>
      _list('/vehicles/$vehicleId/documents');

  Future<void> uploadDocument({
    required int vehicleId,
    required String type,
    required String filename,
    required List<int> bytes,
    String? expiresAt,
  }) async {
    if (bytes.length > 10 * 1024 * 1024) {
      throw ArgumentError('File must be smaller than 10 MB.');
    }
    final ext = filename.toLowerCase().split('.').last;
    final mime = ext == 'pdf'
        ? 'application/pdf'
        : ext == 'png'
        ? 'image/png'
        : 'image/jpeg';
    final data = FormData.fromMap({
      'type': type,
      'expiresAt': ?expiresAt,
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: MediaType.parse(mime),
      ),
    });
    await dio.post(
      '/vehicles/$vehicleId/documents',
      data: data,
      options: Options(contentType: Headers.multipartFormDataContentType),
    );
  }

  Future<void> deleteDocument(int id) async {
    await dio.delete('/documents/$id');
  }

  String documentUrl(int id) => '${ApiConfig.baseUrl}/documents/$id/download';

  Future<List<Map<String, dynamic>>> _list(String path) async {
    final result = await dio.get(path);
    return (result.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}

String apiMessage(Object error) {
  if (error is DioException) {
    final body = error.response?.data;
    if (body is Map && body['message'] != null) return '${body['message']}';
    if (error.response?.statusCode != null) {
      return 'Server error ${error.response!.statusCode}';
    }
    return 'Cannot reach the backend. Check that Spring Boot is running on port 9001.';
  }
  return error.toString();
}

String showDate(String? value) => value == null || value.isEmpty
    ? 'Not set'
    : value.substring(0, value.length >= 10 ? 10 : value.length);

String dateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
