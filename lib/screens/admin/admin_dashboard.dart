import 'package:flutter/material.dart';
import '../../core/theme.dart';

class AdminDashboard extends StatelessWidget {
  final bool showBack;
  const AdminDashboard({super.key, this.showBack = false});
  @override
  Widget build(BuildContext context) {
    final body = PageBody(children: [
      if (showBack) const BackHeader("Today's attendance"),
      const Heading("Today's attendance",
          sub: 'TODO: Wire to app_state.dart (Batrisya)'),
    ]);
    return showBack ? Screen(child: body) : body;
  }
}
