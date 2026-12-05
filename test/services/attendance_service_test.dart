import 'package:edusync/services/attendance_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeFunctionsClient implements FunctionsClient {
  _FakeFunctionsClient(this._handler);

  final Future<FunctionResponse> Function(
    String functionName,
    Map<String, dynamic>? body,
  ) _handler;

  String? lastFunctionName;
  Map<String, dynamic>? lastBody;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #invoke) {
      final name = invocation.positionalArguments[0] as String;
      final body = invocation.namedArguments[#body] as Map<String, dynamic>?;
      lastFunctionName = name;
      lastBody = body;
      return _handler(name, body);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeSupabaseClient implements SupabaseClient {
  _FakeSupabaseClient(this._functions);

  final FunctionsClient _functions;

  @override
  FunctionsClient get functions => _functions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('QrTokenPayload (FR-03)', () {
    test('fromJson parses complete token payload cleanly', () {
      final payload = QrTokenPayload.fromJson({
        'token': 'EDUSYNC:school-1:abcdef1234',
        'school_id': 'school-1',
        'school_name': 'Sekolah Kebangsaan Paya Mebi',
        'refresh_seconds': 4,
        'issued_at': '2026-12-05T06:42:00.000Z',
        'expires_at': '2026-12-05T06:42:06.000Z',
      });

      expect(payload.token, 'EDUSYNC:school-1:abcdef1234');
      expect(payload.schoolId, 'school-1');
      expect(payload.schoolName, 'Sekolah Kebangsaan Paya Mebi');
      expect(payload.refreshSeconds, 4);
      expect(
        payload.expiresAt.difference(payload.issuedAt).inSeconds,
        6,
      );
    });

    test('fromJson applies safe defaults when optional fields are missing', () {
      final payload = QrTokenPayload.fromJson(const {});
      expect(payload.token, '');
      expect(payload.refreshSeconds, 3);
      expect(payload.expiresAt.isAfter(payload.issuedAt), isTrue);
    });
  });

  group('AttendanceVerifyResult (FR-04, FR-05, FR-07, FR-08, BR-11)', () {
    test('isSuccess is true for ok, late, and early outcomes', () {
      expect(
        AttendanceVerifyResult.fromJson(const {'outcome': 'ok'}).isSuccess,
        isTrue,
      );
      expect(
        AttendanceVerifyResult.fromJson(const {'outcome': 'late'}).isSuccess,
        isTrue,
      );
      expect(
        AttendanceVerifyResult.fromJson(const {'outcome': 'early'}).isSuccess,
        isTrue,
      );
    });

    test('isSuccess is false for expired, far, already_recorded, and error',
        () {
      for (final outcome in ['expired', 'far', 'already_recorded', 'error']) {
        final res = AttendanceVerifyResult.fromJson({'outcome': outcome});
        expect(res.isSuccess, isFalse);
      }
    });
  });

  group('AttendanceService Edge Function integration (mocked offline)', () {
    test('generateQrToken invokes generate-qr-token and returns token payload',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        return const FunctionResponse(
          status: 200,
          data: {
            'token': 'EDUSYNC:school-1:998877',
            'school_id': 'school-1',
            'school_name': 'Sekolah Kebangsaan Paya Mebi',
            'refresh_seconds': 3,
            'issued_at': '2026-12-05T06:42:00.000Z',
            'expires_at': '2026-12-05T06:42:05.000Z',
          },
        );
      });
      final service = AttendanceService(
        client: _FakeSupabaseClient(fakeFunctions),
      );

      final qr = await service.generateQrToken(schoolId: 'school-1');
      expect(fakeFunctions.lastFunctionName, 'generate-qr-token');
      expect(fakeFunctions.lastBody, {'school_id': 'school-1'});
      expect(qr.token, 'EDUSYNC:school-1:998877');
      expect(qr.refreshSeconds, 3);
    });

    test('generateQrToken throws descriptive error when backend returns error',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        return const FunctionResponse(
          status: 404,
          data: {'error': 'School not found'},
        );
      });
      final service = AttendanceService(
        client: _FakeSupabaseClient(fakeFunctions),
      );

      await expectLater(
        () => service.generateQrToken(),
        throwsA(isA<Exception>()),
      );
    });

    test('verifyAttendance records on-time check-in within 50m geofence',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        return const FunctionResponse(
          status: 200,
          data: {
            'outcome': 'ok',
            'distance_metres': 12.5,
            'server_timestamp': '2026-12-05T22:42:00.000Z',
            'has_leave_override': false,
            'record': {'is_late': false, 'is_early': false},
          },
        );
      });
      final service = AttendanceService(
        client: _FakeSupabaseClient(fakeFunctions),
      );

      final res = await service.verifyAttendance(
        token: 'EDUSYNC:school-1:valid',
        action: 'check_in',
        latitude: 1.4412,
        longitude: 110.3347,
      );

      expect(fakeFunctions.lastFunctionName, 'verify-attendance');
      expect(fakeFunctions.lastBody?['action'], 'check_in');
      expect(fakeFunctions.lastBody?['is_offline_sync'], isFalse);
      expect(res.isSuccess, isTrue);
      expect(res.outcome, 'ok');
      expect(res.distanceMetres, 12.5);
    });

    test(
        'verifyAttendance parses FunctionException for out-of-geofence (FR-04)',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        throw const FunctionException(
          status: 400,
          details: {
            'outcome': 'far',
            'distance_metres': 142.8,
            'error': 'Outside 50m school geofence (142.8m away).',
          },
          reasonPhrase: 'Bad Request',
        );
      });
      final service = AttendanceService(
        client: _FakeSupabaseClient(fakeFunctions),
      );

      final res = await service.verifyAttendance(
        token: 'EDUSYNC:school-1:valid',
        action: 'check_in',
        latitude: 1.4500,
        longitude: 110.3400,
      );

      expect(res.isSuccess, isFalse);
      expect(res.outcome, 'far');
      expect(res.distanceMetres, 142.8);
      expect(res.errorMessage, contains('50m'));
    });

    test('verifyAttendance parses expired QR screenshot rejection (FR-03)',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        throw const FunctionException(
          status: 400,
          details: {
            'outcome': 'expired',
            'error': 'Expired or invalid QR code. Please scan again.',
          },
        );
      });
      final service = AttendanceService(
        client: _FakeSupabaseClient(fakeFunctions),
      );

      final res = await service.verifyAttendance(
        token: 'EDUSYNC:school-1:old',
        action: 'check_in',
        latitude: 1.4412,
        longitude: 110.3347,
      );

      expect(res.outcome, 'expired');
      expect(res.isSuccess, isFalse);
    });

    test(
        'verifyAttendance forwards original scannedAt for offline sync (NFR-06)',
        () async {
      final originalScanTime = DateTime.utc(2026, 12, 5, 22, 40, 0);
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        return FunctionResponse(
          status: 200,
          data: {
            'outcome': 'late',
            'distance_metres': 18.0,
            'server_timestamp': originalScanTime.toIso8601String(),
          },
        );
      });
      final service = AttendanceService(
        client: _FakeSupabaseClient(fakeFunctions),
      );

      final res = await service.verifyAttendance(
        token: 'EDUSYNC:school-1:offline',
        action: 'check_in',
        latitude: 1.4412,
        longitude: 110.3347,
        isOfflineSync: true,
        scannedAt: originalScanTime,
      );

      expect(fakeFunctions.lastBody?['is_offline_sync'], isTrue);
      expect(
        fakeFunctions.lastBody?['scanned_at'],
        originalScanTime.toIso8601String(),
      );
      expect(res.outcome, 'late');
      expect(res.isSuccess, isTrue);
    });

    test('verifyAttendance handles non-map response gracefully', () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        return const FunctionResponse(status: 200, data: 'unexpected');
      });
      final service = AttendanceService(
        client: _FakeSupabaseClient(fakeFunctions),
      );

      final res = await service.verifyAttendance(
        token: 'EDUSYNC:school-1:valid',
        action: 'check_out',
        latitude: 1.4412,
        longitude: 110.3347,
      );

      expect(res.outcome, 'error');
      expect(res.isSuccess, isFalse);
    });
  });
}
