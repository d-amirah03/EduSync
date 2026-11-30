import 'package:flutter/material.dart';
import '../../core/theme.dart';

class AdminTeachers extends StatelessWidget {
  final bool showBack;
  const AdminTeachers({super.key, this.showBack = false});
  @override
  Widget build(BuildContext context) {
    final body = PageBody(children: [
      if (showBack) const BackHeader('Teachers'),
      const Heading('Teachers', sub: 'TODO: Wire to app_state.dart (Batrisya)'),
    ]);
    return showBack ? Screen(child: body) : body;
  }
}
