import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'admin_dashboard.dart';
import 'admin_reports_screen.dart';
import 'admin_teachers_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int i = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: i, children: const [
            AdminDashboard(),
            AdminReports(),
            AdminTeachers(),
          ]),
        ),
        bottomNavigationBar: BottomNav(
          index: i,
          onTap: (v) => setState(() => i = v),
          items: const [
            NavItem(Icons.grid_view, 'Dashboard'),
            NavItem(Icons.description_outlined, 'Reports'),
            NavItem(Icons.group_outlined, 'Teachers'),
          ],
        ),
      );
}
