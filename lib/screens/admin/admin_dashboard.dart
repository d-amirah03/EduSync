import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';

// Keep class name and `showBack` parameter intact for existing callers
class AdminDashboard extends StatelessWidget {
  final bool showBack;
  const AdminDashboard({super.key, this.showBack = false});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final staff = app.staff;
        final presentCount = staff.where((s) => s.checkIn != '-').length;
        final lateCount =
            staff.where((s) => s.attendanceStatus == 'Late').length;
        final earlyCount =
            staff.where((s) => s.attendanceStatus == 'Left early').length;
        final overrideCount =
            staff.where((s) => s.attendanceStatus == 'Excused').length;

        final body = PageBody(
          children: [
            if (showBack) BackHeader(tr("Today's attendance")),
            Heading(
              tr("Today's attendance"),
              sub:
                  'Teacher cutoff ${app.teacherLateStr} · AKP cutoff ${app.akpLateStr}',
              badge: Pill(
                app.language,
                fg: C.blue,
                bg: C.blueBg,
              ),
            ),
            Row(
              children: [
                Expanded(child: StatCard(tr('Present'), '$presentCount')),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    tr('Late'),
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
                    tr('Early'),
                    '$earlyCount',
                    danger: earlyCount > 0,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(tr('Approved Leave/Out'), '$overrideCount'),
                ),
              ],
            ),
            NoteBox(
              Icons.eco_outlined,
              'Paperless impact (SDG 12.5): ${app.monthlyLogbookPagesSaved} '
              'logbook page(s) replaced this month '
              '(${app.monthlyRecordedScans} digital check-ins @ 25 entries/page).',
              fg: C.green,
              bg: C.greenBg,
            ),
            if (staff.isEmpty)
              NoteBox(
                Icons.info_outline,
                'No staff attendance records available yet.',
                fg: C.muted,
                bg: C.surface,
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < staff.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _DailyAttendanceCard(member: staff[i]),
                  ],
                ],
              ),
          ],
        );

        return showBack ? Screen(child: body) : body;
      },
    );
  }
}

class _DailyAttendanceCard extends StatelessWidget {
  final StaffMember member;
  const _DailyAttendanceCard({required this.member});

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
    final inText = member.checkIn == '-' ? '—' : member.checkIn;
    final outText = member.checkOut == '-' ? '—' : member.checkOut;
    final status = member.attendanceStatus;
    final roleLabel = member.role == UserRole.akp
        ? 'AKP (${member.akpCategory ?? 'Staff'})'
        : 'Teacher';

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
                child: Text(member.name, style: ts(14, w: FontWeight.w600)),
              ),
              Pill(roleLabel, fg: C.blue, bg: C.blueBg),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'In: $inText  ·  Out: $outText',
            style: ts(12, color: C.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (status == 'Excused')
                _labeledBadge(
                  icon: Icons.verified_user_outlined,
                  label: 'Approved Leave/Out',
                  fg: C.green,
                  bg: C.greenBg,
                )
              else if (status == 'Absent' || member.checkIn == '-')
                _labeledBadge(
                  icon: Icons.cancel_outlined,
                  label:
                      member.accountStatus == 'Invited' ? 'Invited' : 'Absent',
                  fg: member.accountStatus == 'Invited' ? C.amber : C.red,
                  bg: member.accountStatus == 'Invited' ? C.amberBg : C.redBg,
                )
              else
                _labeledBadge(
                  icon: Icons.check_circle_outline,
                  label: 'Present',
                  fg: C.green,
                  bg: C.greenBg,
                ),
              if (status == 'Late')
                _labeledBadge(
                  icon: Icons.schedule,
                  label: 'Late',
                  fg: C.amber,
                  bg: C.amberBg,
                ),
              if (status == 'Left early')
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
