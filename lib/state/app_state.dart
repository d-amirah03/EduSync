import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/ai_service.dart';
import '../services/attendance_service.dart';
import '../services/auth_service.dart';
import '../services/offline_queue_service.dart';
import '../services/pdf_service.dart';
import '../services/supabase_config.dart';

enum ScanOutcome { ok, late, expired, far, alreadyRecorded, offline }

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

/// Estimates paper attendance logbook pages replaced (FR-SUS-01, SDG 12.5).
/// Based on a standard 25-entry-per-page school attendance logbook.
int calculateLogbookPagesSaved(
  int attendanceEntries, {
  int entriesPerPage = 25,
}) {
  if (attendanceEntries <= 0 || entriesPerPage <= 0) return 0;
  return (attendanceEntries + entriesPerPage - 1) ~/ entriesPerPage;
}

String _todayMytDateStr() {
  final myt = DateTime.now().toUtc().add(const Duration(hours: 8));
  final y = myt.year.toString().padLeft(4, '0');
  final m = myt.month.toString().padLeft(2, '0');
  final d = myt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String _formatMytIso(dynamic iso) {
  if (iso == null) return '-';
  final parsed = DateTime.tryParse(iso.toString());
  if (parsed == null) return '-';
  final myt = parsed.toUtc().add(const Duration(hours: 8));
  return formatMinutes(myt.hour * 60 + myt.minute);
}

class StaffMember {
  final String id;
  String name;
  String email;
  final UserRole role;
  final String?
      akpCategory; // 'IT', 'Office', 'Other' for AKP; null for teachers
  String accountStatus; // 'Active' or 'Invited'
  String
      attendanceStatus; // 'On time', 'Late', 'Left early', 'Excused', 'Absent', '-'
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
    // Wire the offline queue flush handler directly to verifyAttendance
    _offlineQueue.setSyncHandler((scan) async {
      final action = (scan['action'] as String?) ?? 'check_in';
      final result = await _attendanceService.verifyAttendance(
        token: scan['qrToken'] as String,
        action: action,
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
      if (action == 'check_in' && result.isSuccess) {
        isLate = result.outcome == 'late';
      }
    });
    _offlineQueue.setFlushCompleteHandler((remainingCount) {
      pendingSyncCount = remainingCount;
      pendingSync = remainingCount > 0;
      notifyListeners();
    });
  }

  final AuthService _authService;
  final AttendanceService _attendanceService;
  final AiService _aiService;
  final OfflineQueueService _offlineQueue;

  RealtimeChannel? _attendanceChannel;

  String schoolName = 'Sekolah Kebangsaan Paya Mebi';

  UserRole currentRole = UserRole.teacher;
  String language = 'English';
  bool isSessionRestored = false;
  String? currentUserId;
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

  /// Total recorded digital attendance entries for the active month
  /// (uses live PostgreSQL monthly count from [latestAiSummary] when loaded,
  /// falling back to today's recorded check-ins in local/offline mode).
  int get monthlyRecordedScans {
    final fromSummary = latestAiSummary?.plainTotals['total_records'];
    if (fromSummary is num && fromSummary.toInt() > 0) {
      return fromSummary.toInt();
    }
    return staff.where((s) => s.checkIn != '-').length;
  }

  /// Estimated physical logbook pages replaced this month (FR-SUS-01, SDG 12.5).
  int get monthlyLogbookPagesSaved =>
      calculateLogbookPagesSaved(monthlyRecordedScans);

  static const String _langPrefKey = 'edusync_language';
  static const FlutterSecureStorage _prefStorage = FlutterSecureStorage();

  /// Restores the user's last selected language from local storage.
  Future<void> loadSavedLanguage() async {
    try {
      final saved = await _prefStorage.read(key: _langPrefKey);
      if (saved != null &&
          const {'English', 'Bahasa Melayu', '中文', 'தமிழ்'}.contains(saved)) {
        language = saved;
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Restores an active Supabase session on app startup / browser refresh so
  /// signed-in users are not sent back to the LoginScreen.
  Future<bool> restoreSessionFromSupabase() async {
    if (!SupabaseConfig.isConfigured) return false;
    try {
      final session = SupabaseConfig.client.auth.currentSession;
      if (session == null) return false;

      currentUserEmail = session.user.email;
      final profile = await _authService.fetchCurrentStaffProfile();
      if (profile != null) {
        currentUserId = profile['id'] as String?;
        currentUserName = profile['full_name'] as String?;
        currentSchoolId = profile['school_id'] as String?;
        final roleStr = (profile['role'] as String?) ?? 'teacher';
        if (roleStr == 'admin') {
          currentRole = UserRole.admin;
        } else if (roleStr == 'akp') {
          currentRole = UserRole.akp;
        } else {
          currentRole = UserRole.teacher;
        }
      }
      isSessionRestored = true;
      await loadRulesFromSupabase();
      await loadStaffFromSupabase();
      subscribeToAttendanceRealtime();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Session restore error: $e');
      return false;
    }
  }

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
    await loadRulesFromSupabase();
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
        currentUserId = profile['id']?.toString();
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

      isSessionRestored = true;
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
    isSessionRestored = false;
    currentUserId = null;
    currentUserName = null;
    currentUserEmail = null;
    currentSchoolId = null;
    latestAiSummary = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 2. ADMIN CRUD, ILIKE PREFIX SEARCH, RULES & REALTIME DASHBOARD
  // ---------------------------------------------------------------------------

  Future<void> loadRulesFromSupabase() async {
    if (!SupabaseConfig.isConfigured || currentSchoolId == null) return;
    try {
      final client = SupabaseConfig.client;

      final schoolRow = await client
          .from('schools')
          .select('name, qr_refresh_seconds')
          .eq('id', currentSchoolId!)
          .maybeSingle();
      if (schoolRow != null) {
        final name = schoolRow['name'] as String?;
        if (name != null && name.isNotEmpty) schoolName = name;
        final qr = schoolRow['qr_refresh_seconds'] as int?;
        if (qr != null) qrRefreshSeconds = qr;
      }

      final ruleRows = await client
          .from('attendance_rules')
          .select('role, late_after_min, grace_period_min, early_before_min')
          .eq('school_id', currentSchoolId!);
      for (final r in ruleRows) {
        final role = (r['role'] as String? ?? '').toLowerCase();
        if (role == 'akp') {
          akpLateMin = (r['late_after_min'] as num?)?.toInt() ?? akpLateMin;
          akpGraceMin = (r['grace_period_min'] as num?)?.toInt() ?? akpGraceMin;
          akpEarlyMin = (r['early_before_min'] as num?)?.toInt() ?? akpEarlyMin;
        } else if (role == 'teacher') {
          teacherLateMin =
              (r['late_after_min'] as num?)?.toInt() ?? teacherLateMin;
          teacherGraceMin =
              (r['grace_period_min'] as num?)?.toInt() ?? teacherGraceMin;
          teacherEarlyMin =
              (r['early_before_min'] as num?)?.toInt() ?? teacherEarlyMin;
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Load rules fallback to defaults: $e');
    }
  }

  Future<void> loadStaffFromSupabase({String prefixQuery = ''}) async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final client = SupabaseConfig.client;
      final todayStr = _todayMytDateStr();

      var userQuery = client.from('users').select().neq('role', 'admin');
      final trimmed = prefixQuery.trim();
      if (trimmed.isNotEmpty) {
        // Server-side prefix search (FR-11)
        userQuery = userQuery.ilike('full_name', '$trimmed%');
      }
      final userRows = await userQuery.order('full_name');

      final recordRows = await client
          .from('attendance_records')
          .select(
              'user_id, check_in_at, check_out_at, is_late, is_early, distance_metres')
          .eq('attendance_date', todayStr);

      final leaveRows = await client
          .from('leave_overrides')
          .select('user_id')
          .eq('leave_date', todayStr);

      final recordsByUser = <String, Map<String, dynamic>>{
        for (final r in recordRows) r['user_id'].toString(): r,
      };
      final leaveUserIds = <String>{
        for (final l in leaveRows) l['user_id'].toString(),
      };

      // Sync the signed-in teacher/AKP's own today's status
      if (currentUserId != null && !isAdmin) {
        final myRec = recordsByUser[currentUserId!];
        if (myRec != null) {
          final inStr = _formatMytIso(myRec['check_in_at']);
          final outStr = _formatMytIso(myRec['check_out_at']);
          checkIn = inStr == '-' ? null : inStr;
          checkOut = outStr == '-' ? null : outStr;
          isLate = myRec['is_late'] == true;
        } else {
          checkIn = null;
          checkOut = null;
          isLate = false;
        }
      }

      if (userRows.isNotEmpty) {
        staff
          ..clear()
          ..addAll(userRows.map((u) {
            final uid = u['id'].toString();
            final rec = recordsByUser[uid];
            final hasLeave = leaveUserIds.contains(uid);
            final accountStatus = u['account_status'] as String? ?? 'Active';
            final inStr = _formatMytIso(rec?['check_in_at']);
            final outStr = _formatMytIso(rec?['check_out_at']);

            String attendanceStatus;
            if (hasLeave) {
              attendanceStatus = 'Excused';
            } else if (rec != null) {
              if (rec['is_early'] == true) {
                attendanceStatus = 'Left early';
              } else if (rec['is_late'] == true) {
                attendanceStatus = 'Late';
              } else {
                attendanceStatus = 'On time';
              }
            } else if (accountStatus == 'Invited') {
              attendanceStatus = '-';
            } else {
              attendanceStatus = 'Absent';
            }

            String locationStatus;
            if (hasLeave) {
              locationStatus = 'Approved leave / out-station';
            } else if (rec != null) {
              final dist = rec['distance_metres'];
              locationStatus = dist is num
                  ? 'Verified (${dist.toStringAsFixed(0)} m)'
                  : 'Verified (within 50 m)';
            } else {
              locationStatus = '-';
            }

            return StaffMember.fromJson({
              ...u,
              'check_in_str': inStr,
              'check_out_str': outStr,
              'attendance_status': attendanceStatus,
              'location_status': locationStatus,
            });
          }));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Load staff fallback to local state: $e');
    }
  }

  void subscribeToAttendanceRealtime() {
    if (!SupabaseConfig.isConfigured) return;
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

  Future<Position?> _getCurrentGpsPosition({bool fastOffline = false}) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      if (fastOffline) {
        // In Airplane Mode, A-GPS is unavailable so high-accuracy GPS stalls
        // for the full 6s timeout. Use the cached last known position
        // immediately, or fall back to a brief 1.5s low-accuracy fix.
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) return lastKnown;
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(milliseconds: 1500),
          ),
        );
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  /// Processes a scanned QR token from `mobile_scanner` with live GPS.
  Future<ScanOutcome> submitQrScan({
    required String qrToken,
    required String action, // 'check_in' or 'check_out'
  }) async {
    final scannedAt = DateTime.now();
    final timeStr = formatMinutes(scannedAt.hour * 60 + scannedAt.minute);

    // 1. Check connectivity first so Airplane Mode / offline scans avoid
    //    waiting on a 6-second high-accuracy A-GPS timeout (NFR-06).
    final connectivity = await Connectivity().checkConnectivity();
    final isOffline = connectivity.isEmpty ||
        connectivity.every((r) => r == ConnectivityResult.none);

    // 2. Obtain GPS coordinates (fast cached fix when offline)
    final pos = await _getCurrentGpsPosition(fastOffline: isOffline);
    final lat = pos?.latitude ?? 0.0;
    final lng = pos?.longitude ?? 0.0;

    if (isOffline) {
      _offlineQueue.startNetworkListener();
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

    // 3. Submit directly to `verify-attendance` Edge Function (with timeout)
    try {
      final result = await _attendanceService
          .verifyAttendance(
            token: qrToken,
            action: action,
            latitude: lat,
            longitude: lng,
          )
          .timeout(const Duration(seconds: 6));

      if (result.outcome == 'expired') return ScanOutcome.expired;
      if (result.outcome == 'far') return ScanOutcome.far;
      // BR-11: one check-in and one check-out per day (D-23).
      if (result.outcome == 'already_recorded') {
        return ScanOutcome.alreadyRecorded;
      }

      if (result.isSuccess) {
        final lateFlag = result.outcome == 'late';
        if (action == 'check_out') {
          setCheckOut(timeStr, offline: false);
        } else {
          setCheckIn(timeStr, late: lateFlag, offline: false);
        }
        return lateFlag ? ScanOutcome.late : ScanOutcome.ok;
      }
      // No connection / server unreachable -> save offline, not "expired" (D-29).
      if (result.outcome == 'error') throw Exception(result.errorMessage);
      return ScanOutcome.expired;
    } catch (_) {
      // Network timeout fallback -> save to encrypted offline queue
      _offlineQueue.startNetworkListener();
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
        language: language,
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
    _prefStorage.write(key: _langPrefKey, value: lang).catchError((_) {});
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
