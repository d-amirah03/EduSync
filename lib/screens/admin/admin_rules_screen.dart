import 'package:flutter/material.dart';
import '../../core/theme.dart';

class AdminRulesScreen extends StatelessWidget {
  const AdminRulesScreen({super.key});
  @override
  Widget build(BuildContext context) => const Screen(
        child: PageBody(children: [
          BackHeader('Attendance rules'),
          Text('TODO: R2-F1 Attendance rules (Wan)'),
        ]),
      );
}
