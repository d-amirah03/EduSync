import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../auth/account_screens.dart';
import 'admin_akp_screen.dart';
import 'admin_dashboard.dart';
import 'admin_reports_screen.dart';
import 'admin_rules_screen.dart';
import 'admin_teachers_screen.dart';
import '../staff/teacher_screens.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) => const AdminHomeScreen();
}

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  Widget _menuTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: C.bg,
            border: Border.all(color: C.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: C.blueBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: C.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(14, w: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: ts(12, color: C.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: C.muted),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Screen(
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final invited = app.invitedTeacherCount;
            final staff = app.staff;
            final presentCount = staff.where((s) => s.checkIn != '-').length;
            final lateCount =
                staff.where((s) => s.attendanceStatus == 'Late').length;
            final absentCount =
                staff.where((s) => s.attendanceStatus == 'Absent').length;
            final activeTeachers = app.teachers.length - invited;

            return PageBody(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${shortDate(DateTime.now())} · live',
                        style: ts(12, color: C.muted)),
                    const SizedBox(height: 2),
                    Text(tr('School administrator'),
                        style: ts(22, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(app.schoolName, style: ts(12, color: C.muted)),
                  ],
                ),
                Row(children: [
                  Expanded(child: StatCard(tr('Present'), '$presentCount')),
                  const SizedBox(width: 8),
                  Expanded(
                      child: StatCard(tr('Late'), '$lateCount',
                          danger: lateCount > 0)),
                  const SizedBox(width: 8),
                  Expanded(child: StatCard(tr('Absent'), '$absentCount')),
                ]),
                Column(
                  children: gap([
                    _menuTile(
                      context,
                      icon: Icons.grid_view,
                      title: tr('Attendance dashboard'),
                      subtitle: tr('Live today: present, late, absent'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminDashboard(showBack: true),
                        ),
                      ),
                    ),
                    _menuTile(
                      context,
                      icon: Icons.description_outlined,
                      title: tr('Reports and print'),
                      subtitle: tr('Export, print and view PDF'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminReports(showBack: true),
                        ),
                      ),
                    ),
                    _menuTile(
                      context,
                      icon: Icons.tune,
                      title: 'Attendance rules',
                      subtitle:
                          'Late and early times, QR timing (${app.qrRefreshSeconds}s)',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminRulesScreen(),
                        ),
                      ),
                    ),
                    _menuTile(
                      context,
                      icon: Icons.badge_outlined,
                      title: 'Support staff (AKP)',
                      subtitle: 'IT, office and other staff',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminAkpScreen(),
                        ),
                      ),
                    ),
                    _menuTile(
                      context,
                      icon: Icons.group_outlined,
                      title: 'Manage teachers',
                      subtitle: '$activeTeachers active, $invited invited',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminTeachers(showBack: true),
                        ),
                      ),
                    ),
                    _menuTile(
                      context,
                      icon: Icons.language,
                      title: 'Language and account',
                      subtitle: '${app.language}, email, password',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AccountScreen(showBack: true),
                        ),
                      ),
                    ),
                  ], 10),
                ),
              ],
            );
          },
        ),
      );
}
