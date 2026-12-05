import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stark_vms/main.dart';
import 'package:stark_vms/providers/vehicle_providers.dart';
import 'package:stark_vms/widgets/vehicle_picker.dart';

Map<String, Object> _vehicle(String plate) => {
  'id': 1,
  'vehicleNumber': plate,
  'vehicleType': 'CAR',
  'brand': 'Toyota',
  'model': 'Corolla',
  'fuelType': 'PETROL',
  'status': 'ACTIVE',
};

Dio _dio(Future<List<Map<String, Object>>> Function(String) search) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (options.path == '/vehicles') {
          final rows = await search(
            options.queryParameters['search'] as String? ?? '',
          );
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'content': rows,
                'hasNext': false,
                'totalElements': rows.length,
              },
            ),
          );
        } else if (options.path == '/dashboard') {
          handler.resolve(
            Response(requestOptions: options, data: <String, Object>{}),
          );
        } else {
          handler.resolve(Response(requestOptions: options, data: []));
        }
      },
    ),
  );
  return dio;
}

Future<void> _start(WidgetTester tester, Dio dio, {bool app = false}) async {
  tester.view.physicalSize = const Size(1440, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [dioProvider.overrideWithValue(dio)],
      child: app
          ? const StarkVmsApp()
          : MaterialApp(
              home: Consumer(
                builder: (context, ref, _) => Scaffold(
                  body: TextButton(
                    onPressed: () => pickVehicle(context, ref),
                    child: const Text('Open picker'),
                  ),
                ),
              ),
            ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final screen in ['Documents', 'Maintenance']) {
    testWidgets(
      '$screen picker loads and searches while typing without a click',
      (tester) async {
        final queries = <String>[];
        await _start(
          tester,
          _dio((query) async {
            queries.add(query);
            return query == 'NO-MATCH'
                ? []
                : [_vehicle('DHA-METRO-GA-11-9001')];
          }),
          app: true,
        );
        await tester.tap(find.text(screen).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose vehicle'));
        await tester.pumpAndSettle();
        expect(find.text('DHA-METRO-GA-11-9001'), findsOneWidget);
        expect(queries.last, '');
        final field = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        );
        await tester.enterText(field, 'DHA');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(queries.last, 'DHA');
        expect(find.text('DHA-METRO-GA-11-9001'), findsOneWidget);
        await tester.enterText(field, 'NO-MATCH');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('No vehicles match "NO-MATCH"'),
          findsOneWidget,
        );
        await tester.enterText(field, 'Toyota');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        expect(queries.last, 'Toyota');
        await tester.tap(find.text('DHA-METRO-GA-11-9001'));
        await tester.pumpAndSettle();
        expect(find.text('Change vehicle'), findsOneWidget);
        expect(
          find.text(screen == 'Documents' ? 'Upload file' : 'Add service'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'late results cannot replace a newer query; clearing reloads vehicles',
    (tester) async {
      final old = Completer<List<Map<String, Object>>>();
      await _start(
        tester,
        _dio((query) async {
          if (query == 'OLD') return old.future;
          return [_vehicle(query.isEmpty ? 'INITIAL' : 'LATEST')];
        }),
      );
      await tester.tap(find.text('Open picker'));
      await tester.pumpAndSettle();
      expect(find.text('INITIAL'), findsOneWidget);
      final field = find.byType(TextField);
      await tester.enterText(field, 'OLD');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      await tester.enterText(field, 'NEW');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('LATEST'), findsOneWidget);
      old.complete([_vehicle('STALE')]);
      await tester.pumpAndSettle();
      expect(find.text('STALE'), findsNothing);
      expect(find.text('LATEST'), findsOneWidget);
      await tester.enterText(field, '');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('INITIAL'), findsOneWidget);
      await tester.enterText(field, 'PENDING');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
