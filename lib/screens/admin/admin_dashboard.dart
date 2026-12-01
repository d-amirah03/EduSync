import 'package:flutter/material.dart';
import '../../core/theme.dart'; // Shared UI widgets and colors
import '../../state/app_state.dart'; // Shared app state (rules, check-in/out)

// Attendance status options for a single daily staff record
enum _AttendanceStatus { present, onLeave, outStation, absent }

// Daily attendance record for one staff member (max 1 check-in & 1 check-out)
class _DailyStaffAttendance {
  final String staffId;
  final String name;
  final String roleLabel; // 'Teacher' or 'AKP'
  final String? checkIn; // Single daily check-in time (or null)
  final String? checkOut; // Single daily check-out time (or null)
  final bool isLate;
  final bool isEarlyDeparture;
  final bool hasApprovedOverride; // True for approved leave or out-station
  final _AttendanceStatus status;

  const _DailyStaffAttendance({
    required this.staffId,
    required this.name,
    required this.roleLabel,
    required this.checkIn,
    required this.checkOut,
    this.isLate = false,
    this.isEarlyDeparture = false,
    this.hasApprovedOverride = false,
    required this.status,
  });
}

// Keep class name and `showBack` parameter intact for existing callers
class AdminDashboard extends StatefulWidget {
  final bool showBack;
  const AdminDashboard({super.key, this.showBack = false});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  // Sample daily roster for today's attendance view
  final List<_DailyStaffAttendance> _records = const [
    _DailyStaffAttendance(
      staffId: 'TCH-01',
      name: 'Aminah binti Yusof',
      roleLabel: 'Teacher',
      checkIn: '6:40 AM',
      checkOut: '1:05 PM',
      isLate: false,
      isEarlyDeparture: false,
      status: _AttendanceStatus.present,
    ),
    _DailyStaffAttendance(
      staffId: 'TCH-02',
      name: 'Badrul bin Ismail',
      roleLabel: 'Teacher',
      checkIn: '7:02 AM',
      checkOut: '1:10 PM',
      isLate: true,
      isEarlyDeparture: false,
      status: _AttendanceStatus.present,
    ),
    _DailyStaffAttendance(
      staffId: 'TCH-04',
      name: 'Farhana binti Zulkifli',
      roleLabel: 'Teacher',
      checkIn: null,
      checkOut: null,
      isLate: false,
      isEarlyDeparture: false,
      hasApprovedOverride: true, // Approved leave overrides violations
      status: _AttendanceStatus.onLeave,
    ),
    _DailyStaffAttendance(
      staffId: 'AKP-01',
      name: 'Hafiz bin Razak',
      roleLabel: 'AKP',
      checkIn: '7:25 AM',
      checkOut: '3:55 PM',
      isLate: false,
      isEarlyDeparture: true,
      status: _AttendanceStatus.present,
    ),
    _DailyStaffAttendance(
      staffId: 'AKP-03',
      name: 'Salmah binti Daud',
      roleLabel: 'AKP',
      checkIn: null,
      checkOut: null,
      isLate: false,
      isEarlyDeparture: false,
      hasApprovedOverride: true, // Approved out-station duty override
      status: _AttendanceStatus.outStation,
    ),
    _DailyStaffAttendance(
      staffId: 'TCH-05',
      name: 'Hafizah binti Karim',
      roleLabel: 'Teacher',
      checkIn: null,
      checkOut: null,
      isLate: false,
      isEarlyDeparture: false,
      status: _AttendanceStatus.absent,
    ),
  ];

  // Approved overrides never count as Late or Early violations
  bool _effectiveLate(_DailyStaffAttendance r) =>
      !r.hasApprovedOverride && r.isLate;

  bool _effectiveEarly(_DailyStaffAttendance r) =>
      !r.hasApprovedOverride && r.isEarlyDeparture;

  @override
  Widget build(BuildContext context) {
    // Rebuild automatically when shared `app` state notifies listeners
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final presentCount =
            _records.where((r) => r.status == _AttendanceStatus.present).length;
        final lateCount = _records.where(_effectiveLate).length;
        final earlyCount = _records.where(_effectiveEarly).length;
        final overrideCount =
            _records.where((r) => r.hasApprovedOverride).length;

        final body = PageBody(
          children: [
            if (widget.showBack) const BackHeader("Today's attendance"),
            Heading(
              "Today's attendance",
              sub:
                  'Teacher cutoff ${app.teacherLateStr} · AKP cutoff ${app.akpLateStr}',
              badge: Pill(
                app.language,
                fg: C.blue,
                bg: C.blueBg,
              ),
            ),
            // Summary count cards for today
            Row(
              children: [
                Expanded(child: StatCard('Present', '$presentCount')),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    'Late',
                    '$lateCount',
                    danger: lateCount > 0,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    'Early',
                    '$earlyCount',
                    danger: earlyCount > 0,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                    child: StatCard('Approved Leave/Out', '$overrideCount')),
              ],
            ),
            // Daily attendance list (max 1 check-in & 1 check-out per person)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _records.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _DailyAttendanceCard(
                    record: _records[i],
                    showLate: _effectiveLate(_records[i]),
                    showEarly: _effectiveEarly(_records[i]),
                  ),
                ],
              ],
            ),
          ],
        );

        return widget.showBack ? Screen(child: body) : body;
      },
    );
  }
}

class _DailyAttendanceCard extends StatelessWidget {
  final _DailyStaffAttendance record;
  final bool showLate;
  final bool showEarly;

  const _DailyAttendanceCard({
    required this.record,
    required this.showLate,
    required this.showEarly,
  });

  // Badge showing both an icon and a text label (never color alone)
  Widget _labeledBadge({
    required IconData icon,
    required String label,
    required Color fg,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(label, style: ts(11, w: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inText = record.checkIn ?? '—';
    final outText = record.checkOut ?? '—';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(record.name, style: ts(14, w: FontWeight.w600)),
              ),
              Pill(
                record.roleLabel,
                fg: C.blue,
                bg: C.blueBg,
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Single check-in and single check-out display for the day
          Text(
            'In: $inText  ·  Out: $outText',
            style: ts(12, color: C.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (record.hasApprovedOverride)
                _labeledBadge(
                  icon: Icons.verified_user_outlined,
                  label: record.status == _AttendanceStatus.outStation
                      ? 'Approved Out-Station'
                      : 'Approved Leave',
                  fg: C.green,
                  bg: C.greenBg,
                )
              else if (record.status == _AttendanceStatus.absent)
                _labeledBadge(
                  icon: Icons.cancel_outlined,
                  label: 'Absent',
                  fg: C.red,
                  bg: C.redBg,
                )
              else
                _labeledBadge(
                  icon: Icons.check_circle_outline,
                  label: 'Present',
                  fg: C.green,
                  bg: C.greenBg,
                ),
              if (showLate)
                _labeledBadge(
                  icon: Icons.schedule,
                  label: 'Late',
                  fg: C.amber,
                  bg: C.amberBg,
                ),
              if (showEarly)
                _labeledBadge(
                  icon: Icons.logout,
                  label: 'Early',
                  fg: C.red,
                  bg: C.redBg,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
