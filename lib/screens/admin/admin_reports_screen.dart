import 'package:flutter/material.dart';
import '../../core/theme.dart';

class AdminReports extends StatelessWidget {
  final bool showBack;
  const AdminReports({super.key, this.showBack = false});
  @override
  Widget build(BuildContext context) {
    final body = PageBody(children: [
      if (showBack) const BackHeader('Attendance report'),
      const Heading('Attendance report',
          sub: 'TODO: R2-R1 Reports & AI Summary (Batrisya)'),
    ]);
    return showBack ? Screen(child: body) : body;
  }
}
