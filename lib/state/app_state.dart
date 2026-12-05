import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/ai_service.dart';
import '../services/attendance_service.dart';
import '../services/auth_service.dart';
import '../services/offline_queue_service.dart';
import '../services/pdf_service.dart';
import '../services/supabase_config.dart';

enum ScanOutcome { ok, late, expired, far, offline }

enum UserRole { teacher, admin, akp }

String formatMinutes(int totalMinutes) {
  final normalized = ((totalMinutes % 1440) + 1440) % 1440;
  final h24 = normalized ~/ 60;
  final m = normalized % 60;
  final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
  final period = h24 < 12 ? 'AM' : 'PM';
  return '$h12:${m.toString().padLeft(2, '0')} $period';
}

/// Prefix-only name matcher (FR-11): matches the start of the full name
/// or any word in the name (e.g. "haf" matches "Cikgu Hafiz", "fiz" does not).
bool prefixNameMatch(String fullName, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final n = fullName.trim().toLowerCase();
  if (n.startsWith(q)) return true;
  return n.split(RegExp(r'\s+')).any((part) => part.startsWith(q));
}

class StaffMember {
  final String id;
  String name;
  String email;
  final UserRole role;
  final String?
      akpCategory; // 'IT', 'Office', 'Other' for AKP; null for teachers
  String accountStatus; // 'Active' or 'Invited'
  String attendanceStatus; // 'On time', 'Late', 'Left early', 'Absent', '-'
  String checkIn;
  String checkOut;
  String location;

  StaffMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.akpCategory,
    this.accountStatus = 'Active',
    this.attendanceStatus = 'On time',
    this.checkIn = '-',
    this.checkOut = '-',
    this.location = 'Verified (within 50 m)',
  });

  /// Data contract factory for Supabase integration (Milestone 3 Backend)
  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
        id: json['id']?.toString() ?? '',
        name: json['full_name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        role: (json['role'] as String?) == 'akp'
            ? UserRole.akp
            : UserRole.teacher,
        akpCategory: json['akp_category'] as String?,
        accountStatus: json['account_status'] as String? ?? 'Active',
        attendanceStatus: json['attendance_status'] as String? ?? '-',
        checkIn: json['check_in_str'] as String? ?? '-',
        checkOut: json['check_out_str'] as String? ?? '-',
        location: json['location_status'] as String? ?? '-',
      );
}

class AppState extends ChangeNotifier {
  AppState({
    AuthService? authService,
    AttendanceService? attendanceService,
    AiService? aiService,
    OfflineQueueService? offlineQueueService,
  })  : _authService = authService ?? AuthService(),
        _attendanceService = attendanceService ?? AttendanceService(),
        _aiService = aiService ?? AiService(),
        _offlineQueue = offlineQueueService ?? OfflineQueueService() {
    // Wire the offline queue flush handler directly to Damia's verifyAttendance
    _offlineQueue.setSyncHandler((scan) async {
      final result = await _attendanceService.verifyAttendance(
        token: scan['qrToken'] as String,
        action: (scan['action'] as String?) ?? 'check_in',
        latitude: (scan['lat'] as num).toDouble(),
        longitude: (scan['lng'] as num).toDouble(),
        isOfflineSync: true,
        scannedAt: DateTime.tryParse(scan['scannedAt'] as String? ?? ''),
      );
      if (!result.isSuccess &&
          result.outcome != 'expired' &&
          result.outcome != 'already_recorded') {
        throw Exception(result.errorMessage ?? 'Sync retry needed');
      }
      pendingSync = (await _offlineQueue.getPendingCount()) > 0;
      notifyListeners();
    });
  }

  final AuthService _authService;
  final AttendanceService _attendanceService;
  final AiService _aiService;
  final OfflineQueueService _offlineQueue;

  RealtimeChannel? _attendanceChannel;

  final String schoolName = 'Sekolah Kebangsaan Paya Mebi';

  UserRole currentRole = UserRole.teacher;
  String language = 'English';
  String? currentUserName;
  String? currentUserEmail;
  String? currentSchoolId;
  String? checkIn = '6:42 AM';
  bool isLate = false;
  String? checkOut;
  bool pendingSync = false;
  int pendingSyncCount = 0;

  AiMonthlySummaryResult? latestAiSummary;
  bool isLoadingSummary = false;

  // Configurable attendance rules (stored as minutes from midnight)
  int teacherLateMin = 6 * 60 + 50; // 6:50 AM
  int teacherGraceMin = 5;
  int teacherEarlyMin = 12 * 60 + 50; // 12:50 PM

  int akpLateMin = 7 * 60 + 30; // 7:30 AM
  int akpGraceMin = 5;
  int akpEarlyMin = 16 * 60 + 30; // 4:30 PM

  int qrRefreshSeconds = 3; // 3, 4, or 5 seconds

  // Staff directory (falls back to seeded list until live Supabase loads)
  final List<StaffMember> staff = [
    StaffMember(
      id: 't-01',
      name: 'Cikgu Zanibah',
      email: 'zanibah@moe-dl.edu.my',
      role: UserRole.teacher,
      checkIn: '6:42 AM',
      attendanceStatus: 'On time',
    ),
    StaffMember(
      id: 'akp-01',
      name: 'En. Hafiz',
      email: 'hafiz.it@gmail.com',
      role: UserRole.akp,
      akpCategory: 'IT',
      checkIn: '7:28 AM',
      attendanceStatus: 'On time',
    ),
  ];

  bool get isAdmin => currentRole == UserRole.admin;

  bool get isAkp => currentRole == UserRole.akp;

  String get teacherLateStr => formatMinutes(teacherLateMin);

  String get teacherEarlyStr => formatMinutes(teacherEarlyMin);

  String get akpLateStr => formatMinutes(akpLateMin);

  String get akpEarlyStr => formatMinutes(akpEarlyMin);

  List<StaffMember> get teachers =>
      staff.where((s) => s.role == UserRole.teacher).toList();

  List<StaffMember> get akpStaff =>
      staff.where((s) => s.role == UserRole.akp).toList();

  int get invitedTeacherCount =>
      teachers.where((s) => s.accountStatus == 'Invited').length;

  /// Call once after SupabaseConfig.initialize() to start offline sync & realtime.
  Future<void> initializeLiveServices() async {
    _offlineQueue.startNetworkListener();
    pendingSyncCount = await _offlineQueue.getPendingCount();
    pendingSync = pendingSyncCount > 0;
    if (pendingSync) {
      await _offlineQueue.flushQueue();
      pendingSyncCount = await _offlineQueue.getPendingCount();
      pendingSync = pendingSyncCount > 0;
    }
    await loadStaffFromSupabase();
    subscribeToAttendanceRealtime();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 1. SUPABASE AUTH (DELIMa / AKP / Admin)
  // ---------------------------------------------------------------------------

  Future<bool> signInWithSupabase({
    required String email,
    required String password,
    UserRole? fallbackRole,
  }) async {
    try {
      await _authService.signIn(email.trim(), password);
      currentUserEmail = email.trim();

      final profile = await _authService.fetchCurrentStaffProfile();
      if (profile != null) {
        currentUserName = profile['full_name'] as String?;
        currentSchoolId = profile['school_id'] as String?;
        final roleStr = (profile['role'] as String? ?? '').toLowerCase();
        if (roleStr == 'admin') {
          currentRole = UserRole.admin;
        } else if (roleStr == 'akp') {
          currentRole = UserRole.akp;
        } else {
          currentRole = UserRole.teacher;
        }
      } else if (fallbackRole != null) {
        currentRole = fallbackRole;
      }

      await initializeLiveServices();
      return true;
    } catch (e) {
      debugPrint('Supabase signIn error: $e');
      return false;
    }
  }

  Future<bool> signUpAkpWithSupabase({
    required String email,
    required String password,
  }) async {
    try {
      await _authService.signUp(email.trim(), password);
      return await signInWithSupabase(
        email: email,
        password: password,
        fallbackRole: UserRole.akp,
      );
    } catch (e) {
      debugPrint('Supabase signUp error: $e');
      return false;
    }
  }

  Future<void> signOutSupabase() async {
    await _attendanceChannel?.unsubscribe();
    await _authService.signOut();
    currentUserName = null;
    currentUserEmail = null;
    currentSchoolId = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 2. ADMIN CRUD, ILIKE PREFIX SEARCH & REALTIME DASHBOARD
  // ---------------------------------------------------------------------------

  Future<void> loadStaffFromSupabase({String prefixQuery = ''}) async {
    try {
      final client = SupabaseConfig.client;
      var query = client.from('users').select();
      final trimmed = prefixQuery.trim();
      if (trimmed.isNotEmpty) {
        // Server-side prefix search (FR-11)
        query = query.ilike('full_name', '$trimmed%');
      }
      final rows = await query.order('full_name');
      if (rows.isNotEmpty) {
        staff
          ..clear()
          ..addAll(rows.map((r) => StaffMember.fromJson(r)));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Load staff fallback to local state: $e');
    }
  }

  void subscribeToAttendanceRealtime() {
    try {
      final client = SupabaseConfig.client;
      _attendanceChannel?.unsubscribe();
      _attendanceChannel = client
          .channel('public:attendance_records')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'attendance_records',
            callback: (payload) {
              loadStaffFromSupabase();
            },
          )
          .subscribe();
    } catch (e) {
      debugPrint('Realtime subscription error: $e');
    }
  }

  void addStaff({
    required String name,
    required String email,
    required UserRole role,
    String? akpCategory,
  }) {
    final newMember = StaffMember(
      id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      role: role,
      akpCategory: akpCategory,
      accountStatus: 'Invited',
      attendanceStatus: '-',
      location: '-',
    );
    staff.add(newMember);
    notifyListeners();

    // Persist asynchronously to Supabase
    _insertStaffRemote(newMember);
  }

  Future<void> _insertStaffRemote(StaffMember member) async {
    try {
      if (currentSchoolId == null) {
        debugPrint('Remote addStaff skip: currentSchoolId is null');
        return;
      }
      await SupabaseConfig.client.from('users').insert({
        'school_id': currentSchoolId,
        'full_name': member.name,
        'email': member.email,
        'role': member.role == UserRole.akp ? 'akp' : 'teacher',
        if (member.akpCategory != null) 'akp_category': member.akpCategory,
        'account_status': 'Invited',
      });
      await loadStaffFromSupabase();
    } catch (e) {
      debugPrint('Remote addStaff error: $e');
    }
  }

  void updateStaffName(String id, String newName, String newEmail) {
    final idx = staff.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    staff[idx].name = newName;
    staff[idx].email = newEmail;
    notifyListeners();

    try {
      SupabaseConfig.client
          .from('users')
          .update({'full_name': newName, 'email': newEmail})
          .eq('id', id)
          .then((_) {})
          .catchError((e) => debugPrint('Remote updateStaff error: $e'));
    } catch (e) {
      debugPrint('Supabase not initialized (offline/test mode): $e');
    }
  }

  Future<void> deleteStaff(String id) async {
    staff.removeWhere((s) => s.id == id);
    notifyListeners();
    try {
      await SupabaseConfig.client.from('users').delete().eq('id', id);
    } catch (e) {
      debugPrint('Remote deleteStaff error: $e');
    }
  }

  void updateRules({
    required bool forAkp,
    required int lateMin,
    required int graceMin,
    required int earlyMin,
    required int qrSeconds,
  }) {
    if (forAkp) {
      akpLateMin = lateMin;
      akpGraceMin = graceMin;
      akpEarlyMin = earlyMin;
    } else {
      teacherLateMin = lateMin;
      teacherGraceMin = graceMin;
      teacherEarlyMin = earlyMin;
    }
    qrRefreshSeconds = qrSeconds;
    notifyListeners();

    if (currentSchoolId == null) return;

    try {
      SupabaseConfig.client
          .from('attendance_rules')
          .upsert(
            {
              'school_id': currentSchoolId,
              'role': forAkp ? 'akp' : 'teacher',
              'late_after_min': lateMin,
              'grace_period_min': graceMin,
              'early_before_min': earlyMin,
            },
            onConflict: 'school_id,role',
          )
          .then((_) {})
          .catchError((e) => debugPrint('Remote updateRules error: $e'));

      SupabaseConfig.client
          .from('schools')
          .update({'qr_refresh_seconds': qrSeconds})
          .eq('id', currentSchoolId!)
          .then((_) {})
          .catchError((e) => debugPrint('Remote updateQrSeconds error: $e'));
    } catch (e) {
      debugPrint('Supabase not initialized (offline/test mode): $e');
    }
  }
  // ---------------------------------------------------------------------------
  // 3. LIVE QR CAMERA + 50m GPS + OFFLINE QUEUE FALLBACK
  // ---------------------------------------------------------------------------

  Future<Position?> _getCurrentGpsPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 6),
      ),
    );
  }

  /// Processes a scanned QR token from `mobile_scanner` with live GPS.
  Future<ScanOutcome> submitQrScan({
    required String qrToken,
    required String action, // 'check_in' or 'check_out'
  }) async {
    final scannedAt = DateTime.now();
    final timeStr = formatMinutes(scannedAt.hour * 60 + scannedAt.minute);

    // 1. Obtain GPS coordinates
    final pos = await _getCurrentGpsPosition();
    final lat = pos?.latitude ?? 0.0;
    final lng = pos?.longitude ?? 0.0;

    // 2. Check connectivity; queue encrypted payload if offline (NFR-06)
    final connectivity = await Connectivity().checkConnectivity();
    final isOffline = connectivity.contains(ConnectivityResult.none);

    if (isOffline) {
      await _offlineQueue.enqueueScan(
        qrToken: qrToken,
        action: action,
        lat: lat,
        lng: lng,
        scannedAt: scannedAt.toIso8601String(),
      );
      pendingSyncCount = await _offlineQueue.getPendingCount();
      if (action == 'check_out') {
        setCheckOut(timeStr, offline: true);
      } else {
        setCheckIn(timeStr, offline: true);
      }
      return ScanOutcome.offline;
    }

    // 3. Submit directly to Damia's `verify-attendance` Edge Function
    try {
      final result = await _attendanceService.verifyAttendance(
        token: qrToken,
        action: action,
        latitude: lat,
        longitude: lng,
      );

      if (result.outcome == 'expired') return ScanOutcome.expired;
      if (result.outcome == 'far') return ScanOutcome.far;

      if (result.isSuccess) {
        final lateFlag = result.outcome == 'late';
        if (action == 'check_out') {
          setCheckOut(timeStr, offline: false);
        } else {
          setCheckIn(timeStr, late: lateFlag, offline: false);
        }
        return lateFlag ? ScanOutcome.late : ScanOutcome.ok;
      }
      return ScanOutcome.expired;
    } catch (_) {
      // Network timeout fallback -> save to encrypted offline queue
      await _offlineQueue.enqueueScan(
        qrToken: qrToken,
        action: action,
        lat: lat,
        lng: lng,
        scannedAt: scannedAt.toIso8601String(),
      );
      pendingSyncCount = await _offlineQueue.getPendingCount();
      if (action == 'check_out') {
        setCheckOut(timeStr, offline: true);
      } else {
        setCheckIn(timeStr, offline: true);
      }
      return ScanOutcome.offline;
    }
  }

  /// Generates a fresh 3-5s QR token for UI-09 QR Display Station.
  Future<QrTokenPayload?> fetchStationQrToken({String? schoolId}) async {
    try {
      return await _attendanceService.generateQrToken(schoolId: schoolId);
    } catch (e) {
      debugPrint('QR token fetch error: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // 4. AI MONTHLY SUMMARY + A4 PDF REPORT EXPORT (FR-AI-01 & FR-12)
  // ---------------------------------------------------------------------------

  Future<AiMonthlySummaryResult> fetchMonthlyAiSummary({
    required String month, // 'YYYY-MM'
    bool forceRefresh = false,
  }) async {
    isLoadingSummary = true;
    notifyListeners();
    try {
      final result = await _aiService.getMonthlySummary(
        month: month,
        forceRefresh: forceRefresh,
      );
      latestAiSummary = result;
      return result;
    } finally {
      isLoadingSummary = false;
      notifyListeners();
    }
  }

  Future<void> exportMonthlyPdfReport({
    required String monthLabel,
    String? aiSummaryOverride,
  }) async {
    final summaryText = aiSummaryOverride ??
        (latestAiSummary != null && latestAiSummary!.insights.isNotEmpty
            ? latestAiSummary!.insights.map((i) => '• $i').join('\n')
            : 'Attendance summary generated for $monthLabel.');

    final rows = staff.map((s) {
      return <String, dynamic>{
        'name': s.name,
        'role': s.role == UserRole.akp
            ? 'AKP (${s.akpCategory ?? 'Staff'})'
            : 'Teacher',
        'present':
            s.attendanceStatus == 'On time' || s.attendanceStatus == 'Late'
                ? '1'
                : '0',
        'late': s.attendanceStatus == 'Late' ? '1' : '0',
        'early': s.attendanceStatus == 'Left early' ? '1' : '0',
        'leave': s.attendanceStatus == 'Excused' ? '1' : '0',
      };
    }).toList();

    await PdfService.generateAndPreviewMonthlyReport(
      monthLabel: monthLabel,
      attendanceRows: rows,
      aiSummaryText: summaryText,
    );
  }

  // ---------------------------------------------------------------------------
  // EXISTING UI COMPATIBILITY METHODS (Kept intact for UI Team screens)
  // ---------------------------------------------------------------------------

  void setRole(UserRole role) {
    currentRole = role;
    if (role == UserRole.akp && checkIn == '6:42 AM') {
      checkIn = '7:28 AM';
    } else if (role == UserRole.teacher && checkIn == '7:28 AM') {
      checkIn = '6:42 AM';
    }
    notifyListeners();
  }

  void setLanguage(String lang) {
    language = lang;
    notifyListeners();
  }

  void setCheckIn(String t, {bool late = false, bool offline = false}) {
    checkIn = t;
    isLate = late;
    pendingSync = offline;
    notifyListeners();
  }

  void setCheckOut(String t, {bool offline = false}) {
    checkOut = t;
    pendingSync = offline;
    notifyListeners();
  }

  void resetToMockup() {
    checkIn = isAkp ? '7:28 AM' : '6:42 AM';
    isLate = false;
    checkOut = null;
    pendingSync = false;
    notifyListeners();
  }

  void newDay() {
    checkIn = null;
    isLate = false;
    checkOut = null;
    pendingSync = false;
    notifyListeners();
  }
}

final app = AppState();
