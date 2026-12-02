import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// Result returned by the `generate-qr-token` Supabase Edge Function (FR-03).
class QrTokenPayload {
  final String token;
  final String schoolId;
  final String schoolName;
  final int refreshSeconds;
  final DateTime issuedAt;
  final DateTime expiresAt;

  const QrTokenPayload({
    required this.token,
    required this.schoolId,
    required this.schoolName,
    required this.refreshSeconds,
    required this.issuedAt,
    required this.expiresAt,
  });

  factory QrTokenPayload.fromJson(Map<String, dynamic> json) => QrTokenPayload(
        token: json['token'] as String? ?? '',
        schoolId: json['school_id'] as String? ?? '',
        schoolName: json['school_name'] as String? ?? '',
        refreshSeconds: (json['refresh_seconds'] as num?)?.toInt() ?? 3,
        issuedAt: DateTime.tryParse(json['issued_at'] as String? ?? '') ??
            DateTime.now(),
        expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? '') ??
            DateTime.now().add(const Duration(seconds: 5)),
      );
}

/// Result returned by the `verify-attendance` Supabase Edge Function
/// (FR-01, FR-02, FR-04, FR-05, FR-07, FR-08, BR-11).
class AttendanceVerifyResult {
  /// One of: `'ok'`, `'late'`, `'early'`, `'expired'`, `'far'`,
  /// `'already_recorded'`, `'error'`.
  final String outcome;
  final String? errorMessage;
  final double? distanceMetres;
  final DateTime? serverTimestamp;
  final bool hasLeaveOverride;
  final Map<String, dynamic>? record;

  const AttendanceVerifyResult({
    required this.outcome,
    this.errorMessage,
    this.distanceMetres,
    this.serverTimestamp,
    this.hasLeaveOverride = false,
    this.record,
  });

  bool get isSuccess =>
      outcome == 'ok' || outcome == 'late' || outcome == 'early';

  factory AttendanceVerifyResult.fromJson(Map<String, dynamic> json) =>
      AttendanceVerifyResult(
        outcome: json['outcome'] as String? ?? 'error',
        errorMessage: json['error'] as String?,
        distanceMetres: (json['distance_metres'] as num?)?.toDouble(),
        serverTimestamp: json['server_timestamp'] != null
            ? DateTime.tryParse(json['server_timestamp'] as String)
            : null,
        hasLeaveOverride: json['has_leave_override'] as bool? ?? false,
        record: json['record'] as Map<String, dynamic>?,
      );
}

/// Service handling dynamic QR token generation and server-side attendance
/// verification via Supabase Edge Functions.
class AttendanceService {
  final SupabaseClient? _injectedClient;

  AttendanceService({SupabaseClient? client}) : _injectedClient = client;

  SupabaseClient get _client => _injectedClient ?? SupabaseConfig.client;

  /// Requests a fresh 3-5s rotating QR token for the school display station.
  Future<QrTokenPayload> generateQrToken({String? schoolId}) async {
    final response = await _client.functions.invoke(
      'generate-qr-token',
      body: schoolId != null ? {'school_id': schoolId} : <String, dynamic>{},
    );

    final data = response.data;
    if (data is Map<String, dynamic> && data['token'] != null) {
      return QrTokenPayload.fromJson(data);
    }
    throw Exception(
      (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Failed to generate dynamic QR token',
    );
  }

  /// Submits a scanned QR token and GPS coordinates to `verify-attendance`.
  ///
  /// Set [action] to `'check_in'` or `'check_out'`.
  /// For offline queued scans re-submitted upon reconnection (NFR-06), set
  /// [isOfflineSync] to `true` and pass the original [scannedAt] timestamp.
  Future<AttendanceVerifyResult> verifyAttendance({
    required String token,
    required String action,
    required double latitude,
    required double longitude,
    bool isOfflineSync = false,
    DateTime? scannedAt,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'verify-attendance',
        body: {
          'token': token,
          'action': action,
          'latitude': latitude,
          'longitude': longitude,
          'is_offline_sync': isOfflineSync,
          if (scannedAt != null)
            'scanned_at': scannedAt.toUtc().toIso8601String(),
        },
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AttendanceVerifyResult.fromJson(data);
      }
      return const AttendanceVerifyResult(
        outcome: 'error',
        errorMessage: 'Unexpected response from attendance server.',
      );
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map<String, dynamic>) {
        return AttendanceVerifyResult.fromJson(details);
      }
      return AttendanceVerifyResult(
        outcome: 'error',
        errorMessage: e.reasonPhrase ?? 'Attendance verification failed.',
      );
    }
  }
}
