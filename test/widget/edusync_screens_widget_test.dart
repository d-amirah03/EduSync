import 'package:edusync/main.dart';
import 'package:edusync/screens/admin/admin_home_screen.dart';
import 'package:edusync/screens/staff/teacher_screens.dart';
import 'package:edusync/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void usePhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('LoginScreen widget flows (UI-01, FR-01, FR-10)', () {
    testWidgets('renders EduSync branding, 3 role chips, and Sign in button',
        (WidgetTester tester) async {
      usePhoneViewport(tester);
      await tester.pumpWidget(const EduSyncApp());

      expect(find.text('EduSync'), findsOneWidget);
      expect(find.text('Teacher'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Support staff'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets(
        'tapping Support staff shows AKP note and switches to personal email',
        (WidgetTester tester) async {
      usePhoneViewport(tester);
      await tester.pumpWidget(const EduSyncApp());

      await tester.tap(find.text('Support staff'));
      await tester.pumpAndSettle();

      expect(
        find.text(
            'AKP: school support staff such as IT, office and other staff.'),
        findsOneWidget,
      );
      expect(
        find.text(
            'Personal email works after your admin links it to your account.'),
        findsOneWidget,
      );
    });

    testWidgets('empty Sign in shows required email and password errors',
        (WidgetTester tester) async {
      usePhoneViewport(tester);
      await tester.pumpWidget(const EduSyncApp());

      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your DELIMa ID email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('invalid email and short password show validation errors',
        (WidgetTester tester) async {
      usePhoneViewport(tester);
      await tester.pumpWidget(const EduSyncApp());

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'not-an-email');
      await tester.enterText(fields.at(1), 'short');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter a valid email (e.g. name@moe-dl.edu.my)'),
        findsOneWidget,
      );
      expect(
        find.text('Password must be at least 8 characters'),
        findsOneWidget,
      );
    });

    testWidgets('valid Teacher sign-in navigates to TeacherShell',
        (WidgetTester tester) async {
      usePhoneViewport(tester);
      await tester.pumpWidget(const EduSyncApp());

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'zanibah@moe-dl.edu.my');
      await tester.enterText(fields.at(1), 'Password!2026');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(app.currentRole, UserRole.teacher);
      expect(find.byType(TeacherShell), findsOneWidget);
    });

    testWidgets('valid Admin sign-in navigates to AdminShell',
        (WidgetTester tester) async {
      usePhoneViewport(tester);
      await tester.pumpWidget(const EduSyncApp());

      await tester.tap(find.text('Admin'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'admin@moe-dl.edu.my');
      await tester.enterText(fields.at(1), 'AdminPass!2026');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(app.currentRole, UserRole.admin);
      expect(find.byType(AdminShell), findsOneWidget);
    });
  });
}
