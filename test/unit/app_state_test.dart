import 'package:edusync/services/ai_service.dart';
import 'package:edusync/services/attendance_service.dart';
import 'package:edusync/services/auth_service.dart';
import 'package:edusync/services/offline_queue_service.dart';
import 'package:edusync/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthService extends Fake implements AuthService {
  Map<String, dynamic>? profileToReturn;
  Exception? errorToThrow;
  final List<String> callLog = [];

  @override
  Future<AuthResponse> signIn(String email, String password) async {
    callLog.add('signIn:$email');
    if (errorToThrow != null) throw errorToThrow!;
    return AuthResponse();
  }

  @override
  Future<AuthResponse> signUp(String email, String password) async {
    callLog.add('signUp:$email');
    if (errorToThrow != null) throw errorToThrow!;
    return AuthResponse();
  }

  @override
  Future<void> signOut() async {
    callLog.add('signOut');
  }

  @override
  Future<Map<String, dynamic>?> fetchCurrentStaffProfile() async {
    callLog.add('fetchProfile');
    return profileToReturn;
  }
}

class _FakeAttendanceService extends Fake implements AttendanceService {
  QrTokenPayload? qrToReturn;
  AttendanceVerifyResult verifyResult =
      const AttendanceVerifyResult(outcome: 'ok');
  Exception? errorToThrow;
  bool lastIsOfflineSync = false;

  @override
  Future<QrTokenPayload> generateQrToken({String? schoolId}) async {
    if (errorToThrow != null) throw errorToThrow!;
    return qrToReturn!;
  }

  @override
  Future<AttendanceVerifyResult> verifyAttendance({
    required String token,
    required String action,
    required double latitude,
    required double longitude,
    bool isOfflineSync = false,
    DateTime? scannedAt,
  }) async {
    lastIsOfflineSync = isOfflineSync;
    if (errorToThrow != null) throw errorToThrow!;
    return verifyResult;
  }
}

class _FakeAiService extends Fake implements AiService {
  AiMonthlySummaryResult? summaryToReturn;

  @override
  Future<AiMonthlySummaryResult> getMonthlySummary({
    required String month,
    bool forceRefresh = false,
    String language = 'English',
  }) async {
    return summaryToReturn ??
        AiMonthlySummaryResult(
          month: month,
          insights: const ['98% punctuality rate across all staff.'],
          plainTotals: const {'present': 20, 'late': 1},
          provider: 'gemini',
        );
  }
}

class _FakeOfflineQueueService extends Fake implements OfflineQueueService {
  Future<void> Function(Map<String, dynamic> scan)? attachedHandler;
  void Function(int remainingCount)? flushCompleteHandler;
  int pendingCount = 0;
  bool listenerStarted = false;
  int flushCalls = 0;

  @override
  void setSyncHandler(
      Future<void> Function(Map<String, dynamic> scan) handler) {
    attachedHandler = handler;
  }

  @override
  void setFlushCompleteHandler(void Function(int remainingCount) handler) {
    flushCompleteHandler = handler;
  }

  @override
  void startNetworkListener() {
    listenerStarted = true;
  }

  @override
  Future<int> getPendingCount() async => pendingCount;

  @override
  Future<void> flushQueue() async {
    flushCalls++;
    flushCompleteHandler?.call(pendingCount);
  }
}

void main() {
  late _FakeAuthService fakeAuth;
  late _FakeAttendanceService fakeAttendance;
  late _FakeAiService fakeAi;
  late _FakeOfflineQueueService fakeQueue;
  late AppState state;

  setUp(() {
    fakeAuth = _FakeAuthService();
    fakeAttendance = _FakeAttendanceService();
    fakeAi = _FakeAiService();
    fakeQueue = _FakeOfflineQueueService();
    state = AppState(
      authService: fakeAuth,
      attendanceService: fakeAttendance,
      aiService: fakeAi,
      offlineQueueService: fakeQueue,
    );
  });

  group('StaffMember.fromJson', () {
    test('parses teacher JSON payload accurately', () {
      final member = StaffMember.fromJson({
        'id': 'u-10',
        'full_name': 'Cikgu Amirah',
        'email': 'amirah@moe-dl.edu.my',
        'role': 'teacher',
        'account_status': 'Active',
        'attendance_status': 'On time',
        'check_in_str': '6:40 AM',
        'check_out_str': '1:10 PM',
        'location_status': 'Verified (within 50 m)',
      });

      expect(member.id, 'u-10');
      expect(member.name, 'Cikgu Amirah');
      expect(member.role, UserRole.teacher);
      expect(member.checkIn, '6:40 AM');
    });

    test('parses AKP JSON payload and uses safe defaults for missing fields',
        () {
      final member = StaffMember.fromJson({
        'id': 42,
        'full_name': 'En. Hafiz',
        'role': 'akp',
        'akp_category': 'IT',
      });

      expect(member.id, '42');
      expect(member.role, UserRole.akp);
      expect(member.akpCategory, 'IT');
      expect(member.accountStatus, 'Active');
      expect(member.attendanceStatus, '-');
    });
  });

  group('AppState roles, language & daily attendance state', () {
    test('setRole switches roles and updates default check-in times', () {
      state.setRole(UserRole.akp);
      expect(state.isAkp, isTrue);
      expect(state.checkIn, '7:28 AM');

      state.setRole(UserRole.teacher);
      expect(state.isAkp, isFalse);
      expect(state.checkIn, '6:42 AM');

      state.setRole(UserRole.admin);
      expect(state.isAdmin, isTrue);
    });

    test('setLanguage updates language and notifies listeners', () {
      var notified = 0;
      state.addListener(() => notified++);

      state.setLanguage('Bahasa Melayu');

      expect(state.language, 'Bahasa Melayu');
      expect(notified, 1);
    });

    test('setCheckIn and setCheckOut update flags correctly', () {
      state.setCheckIn('7:02 AM', late: true, offline: true);
      expect(state.checkIn, '7:02 AM');
      expect(state.isLate, isTrue);
      expect(state.pendingSync, isTrue);

      state.setCheckOut('1:05 PM', offline: false);
      expect(state.checkOut, '1:05 PM');
      expect(state.pendingSync, isFalse);
    });

    test('newDay clears daily attendance and resetToMockup restores defaults',
        () {
      state.setRole(UserRole.akp);
      state.newDay();
      expect(state.checkIn, isNull);
      expect(state.checkOut, isNull);
      expect(state.isLate, isFalse);

      state.resetToMockup();
      expect(state.checkIn, '7:28 AM');
      expect(state.pendingSync, isFalse);
    });
  });

  group('AppState staff CRUD & attendance rules', () {
    test('addStaff adds an invited staff member and updates counts', () {
      final beforeCount = state.teachers.length;

      state.addStaff(
        name: 'Cikgu Farid',
        email: 'farid@moe-dl.edu.my',
        role: UserRole.teacher,
      );

      expect(state.teachers.length, beforeCount + 1);
      expect(state.invitedTeacherCount, 1);
    });

    test('updateStaffName updates matching member and ignores unknown IDs', () {
      state.updateStaffName('t-01', 'Cikgu Zanibah Kawi', 'z@moe-dl.edu.my');
      final updated = state.staff.firstWhere((s) => s.id == 't-01');
      expect(updated.name, 'Cikgu Zanibah Kawi');
      expect(updated.email, 'z@moe-dl.edu.my');

      // Unknown ID should not throw
      state.updateStaffName('non-existent', 'Nobody', 'none@test.com');
    });

    test('deleteStaff removes matching member from local list', () async {
      await state.deleteStaff('akp-01');

      expect(state.akpStaff, isEmpty);
    });

    test('updateRules updates teacher shift rules and QR refresh seconds', () {
      state.updateRules(
        forAkp: false,
        lateMin: 7 * 60,
        graceMin: 10,
        earlyMin: 13 * 60,
        qrSeconds: 5,
      );

      expect(state.teacherLateStr, '7:00 AM');
      expect(state.teacherGraceMin, 10);
      expect(state.teacherEarlyStr, '1:00 PM');
      expect(state.qrRefreshSeconds, 5);
    });

    test('updateRules updates AKP rules without altering teacher rules', () {
      final originalTeacherLate = state.teacherLateMin;

      state.updateRules(
        forAkp: true,
        lateMin: 8 * 60,
        graceMin: 15,
        earlyMin: 17 * 60,
        qrSeconds: 4,
      );

      expect(state.akpLateStr, '8:00 AM');
      expect(state.akpEarlyStr, '5:00 PM');
      expect(state.teacherLateMin, originalTeacherLate);
    });
  });

  group('AppState Supabase Auth, QR, AI & Offline wiring', () {
    test('signInWithSupabase stores user profile, schoolId, and role',
        () async {
      fakeAuth.profileToReturn = {
        'full_name': 'Pn. Jariah',
        'school_id': 'school-sk-mebi',
        'role': 'admin',
      };

      final ok = await state.signInWithSupabase(
        email: '  admin@moe-dl.edu.my  ',
        password: 'password123',
      );

      expect(ok, isTrue);
      expect(state.currentUserEmail, 'admin@moe-dl.edu.my');
      expect(state.currentUserName, 'Pn. Jariah');
      expect(state.currentSchoolId, 'school-sk-mebi');
      expect(state.currentRole, UserRole.admin);
      expect(fakeQueue.listenerStarted, isTrue);
    });

    test('signInWithSupabase returns false on AuthService failure', () async {
      fakeAuth.errorToThrow = Exception('Invalid credentials');

      final ok = await state.signInWithSupabase(
        email: 'bad@moe-dl.edu.my',
        password: 'wrong',
      );

      expect(ok, isFalse);
    });

    test('signUpAkpWithSupabase calls signUp first then signs in as AKP',
        () async {
      fakeAuth.profileToReturn = null;

      final ok = await state.signUpAkpWithSupabase(
        email: 'akp@gmail.com',
        password: 'StrongPassword!1',
      );

      expect(ok, isTrue);
      expect(fakeAuth.callLog.first, 'signUp:akp@gmail.com');
      expect(fakeAuth.callLog[1], 'signIn:akp@gmail.com');
      expect(state.currentRole, UserRole.akp);
    });

    test('signOutSupabase clears session fields', () async {
      state.currentUserName = 'Cikgu Zanibah';
      state.currentUserEmail = 'zanibah@moe-dl.edu.my';
      state.currentSchoolId = 'school-01';

      await state.signOutSupabase();

      expect(state.currentUserName, isNull);
      expect(state.currentUserEmail, isNull);
      expect(state.currentSchoolId, isNull);
      expect(fakeAuth.callLog, contains('signOut'));
    });

    test('fetchStationQrToken returns payload and handles errors safely',
        () async {
      fakeAttendance.qrToReturn = QrTokenPayload(
        token: 'QR-LIVE-999',
        schoolId: 'school-01',
        schoolName: 'SK Paya Mebi',
        refreshSeconds: 4,
        issuedAt: DateTime(2026, 12, 5, 6, 40),
        expiresAt: DateTime(2026, 12, 5, 6, 40, 4),
      );

      final payload = await state.fetchStationQrToken(schoolId: 'school-01');
      expect(payload?.token, 'QR-LIVE-999');

      fakeAttendance.errorToThrow = Exception('Edge function offline');
      final failed = await state.fetchStationQrToken();
      expect(failed, isNull);
    });

    test('fetchMonthlyAiSummary toggles loading flag and caches result',
        () async {
      final result = await state.fetchMonthlyAiSummary(month: '2026-12');

      expect(state.isLoadingSummary, isFalse);
      expect(state.latestAiSummary, same(result));
      expect(result.provider, 'gemini');
      expect(result.insights, isNotEmpty);
    });

    test('offline queue sync handler forwards scans with isOfflineSync=true',
        () async {
      expect(fakeQueue.attachedHandler, isNotNull);

      fakeAttendance.verifyResult = const AttendanceVerifyResult(outcome: 'ok');
      await fakeQueue.attachedHandler!({
        'qrToken': 'QR-OFFLINE-1',
        'action': 'check_in',
        'lat': 1.45,
        'lng': 110.33,
        'scannedAt': '2026-12-05T06:45:00.000Z',
      });
      expect(fakeAttendance.lastIsOfflineSync, isTrue);

      // Retryable error should throw so OfflineQueueService keeps the scan
      fakeAttendance.verifyResult = const AttendanceVerifyResult(
        outcome: 'error',
        errorMessage: 'Temporary server error',
      );
      expect(
        () => fakeQueue.attachedHandler!({
          'qrToken': 'QR-OFFLINE-2',
          'action': 'check_in',
          'lat': 1.45,
          'lng': 110.33,
        }),
        throwsException,
      );
    });
  });
}
