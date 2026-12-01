import 'package:flutter/foundation.dart';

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
  final String schoolName = 'Sekolah Kebangsaan Paya Mebi';

  UserRole currentRole = UserRole.teacher;
  String language = 'English';

  String? checkIn = '6:42 AM';
  bool isLate = false;
  String? checkOut;
  bool pendingSync = false;

  // Configurable attendance rules (stored as minutes from midnight)
  int teacherLateMin = 6 * 60 + 50; // 6:50 AM
  int teacherGraceMin = 5;
  int teacherEarlyMin = 12 * 60 + 50; // 12:50 PM

  int akpLateMin = 7 * 60 + 30; // 7:30 AM
  int akpGraceMin = 5;
  int akpEarlyMin = 16 * 60 + 30; // 4:30 PM

  int qrRefreshSeconds = 3; // 3, 4, or 5 seconds

  // Centralized mock directory (Teachers + AKP support staff)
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
      id: 't-02',
      name: 'Cikgu Aina',
      email: 'aina@moe-dl.edu.my',
      role: UserRole.teacher,
      checkIn: '6:42 AM',
      attendanceStatus: 'On time',
    ),
    StaffMember(
      id: 't-03',
      name: 'Cikgu Hafiz',
      email: 'hafiz@moe-dl.edu.my',
      role: UserRole.teacher,
      checkIn: '7:05 AM',
      attendanceStatus: 'Late',
    ),
    StaffMember(
      id: 't-04',
      name: 'Cikgu Mei Ling',
      email: 'meiling@moe-dl.edu.my',
      role: UserRole.teacher,
      checkIn: '6:58 AM',
      attendanceStatus: 'Late',
    ),
    StaffMember(
      id: 't-05',
      name: 'Cikgu Daud',
      email: 'daud@moe-dl.edu.my',
      role: UserRole.teacher,
      checkIn: '6:44 AM',
      checkOut: '12:30 PM',
      attendanceStatus: 'Left early',
    ),
    StaffMember(
      id: 't-06',
      name: 'Cikgu Siti',
      email: 'siti@moe-dl.edu.my',
      role: UserRole.teacher,
      checkIn: '6:31 AM',
      attendanceStatus: 'On time',
    ),
    StaffMember(
      id: 't-07',
      name: 'Cikgu Ramli',
      email: 'ramli@moe-dl.edu.my',
      role: UserRole.teacher,
      checkIn: '6:35 AM',
      attendanceStatus: 'On time',
    ),
    StaffMember(
      id: 't-08',
      name: 'Cikgu Jamal',
      email: 'jamal@moe-dl.edu.my',
      role: UserRole.teacher,
      attendanceStatus: 'Absent',
      location: '-',
    ),
    StaffMember(
      id: 't-09',
      name: 'Cikgu Farah',
      email: 'farah@moe-dl.edu.my',
      role: UserRole.teacher,
      accountStatus: 'Invited',
      attendanceStatus: '-',
      location: '-',
    ),
    StaffMember(
      id: 't-10',
      name: 'Cikgu Nurul',
      email: 'nurul@moe-dl.edu.my',
      role: UserRole.teacher,
      accountStatus: 'Invited',
      attendanceStatus: '-',
      location: '-',
    ),
    // Support staff (AKP): 2 IT, 2 Office, 2 Other
    StaffMember(
      id: 'akp-01',
      name: 'En. Hafiz',
      email: 'hafiz.it@gmail.com',
      role: UserRole.akp,
      akpCategory: 'IT',
      checkIn: '7:28 AM',
      attendanceStatus: 'On time',
    ),
    StaffMember(
      id: 'akp-02',
      name: 'Cik Aisyah',
      email: 'aisyah.it@gmail.com',
      role: UserRole.akp,
      akpCategory: 'IT',
      checkIn: '7:36 AM',
      attendanceStatus: 'Late',
    ),
    StaffMember(
      id: 'akp-03',
      name: 'Pn. Salmah',
      email: 'salmah.office@gmail.com',
      role: UserRole.akp,
      akpCategory: 'Office',
      checkIn: '7:15 AM',
      attendanceStatus: 'On time',
    ),
    StaffMember(
      id: 'akp-04',
      name: 'En. Razak',
      email: 'razak.office@gmail.com',
      role: UserRole.akp,
      akpCategory: 'Office',
      checkIn: '7:22 AM',
      attendanceStatus: 'On time',
    ),
    StaffMember(
      id: 'akp-05',
      name: 'En. Badrul',
      email: 'badrul.akp@gmail.com',
      role: UserRole.akp,
      akpCategory: 'Other',
      checkIn: '7:10 AM',
      attendanceStatus: 'On time',
    ),
    StaffMember(
      id: 'akp-06',
      name: 'Pn. Liyana',
      email: 'liyana.akp@gmail.com',
      role: UserRole.akp,
      akpCategory: 'Other',
      accountStatus: 'Invited',
      attendanceStatus: '-',
      location: '-',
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

  void addStaff({
    required String name,
    required String email,
    required UserRole role,
    String? akpCategory,
  }) {
    staff.add(
      StaffMember(
        id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        email: email,
        role: role,
        akpCategory: akpCategory,
        accountStatus: 'Invited',
        attendanceStatus: '-',
        location: '-',
      ),
    );
    notifyListeners();
  }

  void updateStaffName(String id, String newName, String newEmail) {
    final idx = staff.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    staff[idx].name = newName;
    staff[idx].email = newEmail;
    notifyListeners();
  }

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
