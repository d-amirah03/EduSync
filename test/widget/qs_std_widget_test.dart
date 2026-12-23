// STD Table 2.1 widget tests owned by Qhairunnisa Shahirah (Mobile Architect).
// Covers FR-01 (check-in + onboarding), FR-02 (check-out), FR-03 (3-5 s
// station refresh), FR-06 (live dashboard) and FR-09 (icon + colour flags).
// Runs in demo mode (no --dart-define), so no Supabase calls are made.
// Test names start with the STD Test ID so each row in STD Table 2.1 and
// TSPi LOGTEST can be traced to one test.
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:edusync/core/theme.dart';
import 'package:edusync/main.dart';
import 'package:edusync/screens/desktop/desktop_screens.dart';
import 'package:edusync/screens/staff/station_screen.dart';
import 'package:edusync/screens/staff/teacher_screens.dart';
import 'package:edusync/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void useViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(false),
      home: Scaffold(body: page),
    ));
    await tester.pump();
  }

  // Keeps the shared sample staff list identical between tests.
  late List<Map<String, String>> staffSnapshot;
  late int staffCount;
  setUp(() {
    staffCount = app.staff.length;
    staffSnapshot = [
      for (final s in app.staff)
        {
          'checkIn': s.checkIn,
          'checkOut': s.checkOut,
          'status': s.attendanceStatus,
        }
    ];
    app.setRole(UserRole.teacher);
    app.newDay();
  });
  tearDown(() {
    while (app.staff.length > staffCount) {
      app.staff.removeLast();
    }
    for (var i = 0; i < staffCount; i++) {
      app.staff[i].checkIn = staffSnapshot[i]['checkIn']!;
      app.staff[i].checkOut = staffSnapshot[i]['checkOut']!;
      app.staff[i].attendanceStatus = staffSnapshot[i]['status']!;
    }
    app.updateRules(
      forAkp: false,
      lateMin: app.teacherLateMin,
      graceMin: app.teacherGraceMin,
      earlyMin: app.teacherEarlyMin,
      qrSeconds: 3,
    );
  });

  group('FR-01 sign-in and onboarding (UI-01)', () {
    testWidgets('TC-AUTH-03 password boundary: 7 chars rejected, 8 accepted',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      await tester.pumpWidget(const EduSyncApp());

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'zanibah@moe-dl.edu.my');
      await tester.enterText(fields.at(1), 'Pass!20'); // 7 characters
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(
          find.text('Password must be at least 8 characters'), findsOneWidget);
      expect(find.byType(TeacherShell), findsNothing);

      await tester.enterText(fields.at(1), 'Pass!202'); // exactly 8
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.byType(TeacherShell), findsOneWidget);
    });

    testWidgets('TC-AUTH-04 AKP with personal email is routed to UI-02',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      await tester.pumpWidget(const EduSyncApp());

      await tester.tap(find.text('Support staff'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'hafiz.akp@gmail.com');
      await tester.enterText(fields.at(1), 'Hafiz!2026');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(app.currentRole, UserRole.akp);
      expect(find.byType(TeacherShell), findsOneWidget);
    });
  });

  group('FR-01 / FR-02 scan flow (UI-02, UI-03, UI-04)', () {
    testWidgets('TC-QR-01 valid check-in scan shows "Checked in" + On time',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      await pumpPage(tester, const ScanScreen(checkingOut: false));

      await tester.tap(find.byIcon(Icons.qr_code_2));
      await tester.pumpAndSettle();

      expect(find.text('Checked in'), findsOneWidget);
      expect(find.text('On time'), findsOneWidget);
      expect(app.checkIn, '6:42 AM');
      expect(app.isLate, isFalse);
    });

    testWidgets('TC-QR-02 expired QR is rejected and nothing is saved',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      await pumpPage(tester, const ScanScreen(checkingOut: false));

      await tester.tap(find.text('QR expired'));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.qr_code_2));
      await tester.pumpAndSettle();

      expect(find.text('This QR code has expired'), findsOneWidget);
      expect(find.text('Scan again'), findsOneWidget);
      expect(app.checkIn, isNull);
    });

    testWidgets('TC-QR-04 valid check-out after check-in records the time',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      app.setCheckIn('6:42 AM');
      await pumpPage(tester, const ScanScreen(checkingOut: true));

      await tester.tap(find.byIcon(Icons.qr_code_2));
      await tester.pumpAndSettle();

      expect(app.checkOut, '12:58 PM');
      expect(find.text('Checked out at 12:58 PM'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('TC-QR-05 check-out outside 50 m is rejected', (tester) async {
      useViewport(tester, const Size(420, 900));
      app.setCheckIn('6:42 AM');
      await pumpPage(tester, const ScanScreen(checkingOut: true));

      await tester.tap(find.text('Too far'));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.qr_code_2));
      await tester.pumpAndSettle();

      expect(find.text('You are too far from the school'), findsOneWidget);
      expect(app.checkOut, isNull);
    });

    testWidgets('TC-QR-06 home button moves in -> out -> all done',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      await pumpPage(tester, const TeacherHome());
      expect(find.text('Scan to check in'), findsWidgets);

      app.setCheckIn('6:42 AM');
      await tester.pump();
      expect(find.text('Scan to check out'), findsWidgets);

      app.setCheckOut('12:58 PM');
      await tester.pump();
      expect(find.text('All done for today'), findsWidgets);
      expect(find.text('Scan to check in'), findsNothing);
    });

    testWidgets(
        'TC-QR-07 second check-out today shows "Already recorded today"',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      app.setCheckIn('6:42 AM');
      app.setCheckOut('12:58 PM');
      await pumpPage(tester, const ScanScreen(checkingOut: true));

      await tester.ensureVisible(find.text('Already recorded'));
      await tester.tap(find.text('Already recorded'));
      await tester.pump();
      await tester.ensureVisible(find.byIcon(Icons.qr_code_2));
      await tester.tap(find.byIcon(Icons.qr_code_2));
      await tester.pumpAndSettle();

      // D-23: no longer shown as "expired"; first time is kept (BR-11).
      expect(find.text('Already recorded today'), findsOneWidget);
      expect(find.text('This QR code has expired'), findsNothing);
      expect(app.checkOut, '12:58 PM');
    });
  });

  group('FR-03 QR station refresh (UI-09)', () {
    Future<void> expectCycle(WidgetTester tester, int seconds) async {
      app.updateRules(
        forAkp: false,
        lateMin: app.teacherLateMin,
        graceMin: app.teacherGraceMin,
        earlyMin: app.teacherEarlyMin,
        qrSeconds: seconds,
      );
      await pumpPage(tester, const StationScreen());
      expect(
          find.textContaining('New QR code every ${seconds}s'), findsOneWidget);
      expect(find.textContaining('Next code in ${seconds}s'), findsOneWidget);

      for (var left = seconds - 1; left >= 1; left--) {
        await tester.pump(const Duration(seconds: 1));
        expect(find.textContaining('Next code in ${left}s'), findsOneWidget);
      }
      // At 0 the countdown resets, which is when a new code is issued.
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Next code in ${seconds}s'), findsOneWidget);

      // Unmount so the periodic timer is cancelled.
      await tester.pumpWidget(const SizedBox());
    }

    testWidgets('TC-STN-01 default 3 s cycle resets after exactly 3 s',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      await expectCycle(tester, 3);
    });

    testWidgets('TC-STN-02 upper boundary 5 s cycle resets after exactly 5 s',
        (tester) async {
      useViewport(tester, const Size(420, 900));
      await expectCycle(tester, 5);
    });
  });

  group('FR-06 live dashboard (UI-07)', () {
    testWidgets('TC-DASH-01 shows counts and both roles', (tester) async {
      useViewport(tester, const Size(1400, 1000));
      await pumpPage(tester, DeskDashboard(onExport: () {}));

      final present = app.staff.where((s) => s.checkIn != '-').length;
      expect(find.text('Present'), findsWidgets);
      expect(find.text('$present'), findsOneWidget);
      expect(find.text('Cikgu Zanibah'), findsOneWidget);
      expect(find.text('En. Hafiz'), findsOneWidget);
      expect(find.text('Teacher'), findsWidgets);
      expect(find.textContaining('AKP ('), findsWidgets);
    });

    testWidgets('TC-DASH-02 no scans yet shows 0 Present and lists staff',
        (tester) async {
      useViewport(tester, const Size(1400, 1000));
      for (final s in app.staff) {
        s.checkIn = '-';
        s.checkOut = '-';
        s.attendanceStatus = '-';
      }
      await pumpPage(tester, DeskDashboard(onExport: () {}));

      // Present, Late, Left early and Absent cards all read 0.
      expect(find.text('0'), findsNWidgets(4));
      expect(find.text('Cikgu Zanibah'), findsOneWidget);
      expect(find.text('En. Hafiz'), findsOneWidget);
    });

    testWidgets('TC-DASH-03 a new late check-in appears without reload',
        (tester) async {
      useViewport(tester, const Size(1400, 1000));
      await pumpPage(tester, DeskDashboard(onExport: () {}));
      expect(find.text('Cikgu Aina'), findsNothing);
      final clocksBefore = find.byIcon(Icons.schedule).evaluate().length;

      app.addStaff(
          name: 'Cikgu Aina',
          email: 'aina@moe-dl.edu.my',
          role: UserRole.teacher);
      final added = app.staff.last;
      added.checkIn = '7:05 AM';
      added.attendanceStatus = 'Late';
      // Same notify path the Realtime callback triggers.
      app.updateStaffName(added.id, added.name, added.email);
      await tester.pump();

      expect(find.text('Cikgu Aina'), findsOneWidget);
      expect(find.text('7:05 AM'), findsOneWidget);
      // FR-09: the new row carries the red clock icon of a Late pill.
      expect(find.byIcon(Icons.schedule).evaluate().length, clocksBefore + 1);
    });

    testWidgets('TC-DASH-05 network drop shows a "Connection lost" banner',
        (tester) async {
      useViewport(tester, const Size(1400, 1000));
      final net = StreamController<List<ConnectivityResult>>();
      addTearDown(net.close);
      await pumpPage(
          tester, DeskDashboard(onExport: () {}, connectivity: net.stream));
      expect(find.textContaining('Connection lost'), findsNothing);

      net.add([ConnectivityResult.none]);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Connection lost'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off), findsOneWidget);

      net.add([ConnectivityResult.wifi]);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Connection lost'), findsNothing);
    });
  });

  group('FR-09 icon + colour + text flags (UI-07, UI-08)', () {
    Future<Icon> pumpPill(WidgetTester tester, String status) async {
      await pumpPage(tester, Center(child: statusPill(status)));
      expect(find.text(status), findsOneWidget);
      return tester.widget<Icon>(find.byType(Icon));
    }

    testWidgets('TC-FLAG-01a Late = red + clock icon + word', (tester) async {
      final icon = await pumpPill(tester, 'Late');
      expect(icon.icon, Icons.schedule);
      expect(icon.color, C.red);
    });

    testWidgets('TC-FLAG-01b Left early = red + exit icon + word',
        (tester) async {
      final icon = await pumpPill(tester, 'Left early');
      expect(icon.icon, Icons.logout);
      expect(icon.color, C.red);
    });

    testWidgets('TC-FLAG-02 On time is never red', (tester) async {
      final icon = await pumpPill(tester, 'On time');
      expect(icon.icon, Icons.check_circle_outline);
      expect(icon.color, C.green);
      expect(icon.color, isNot(C.red));
    });

    testWidgets('TC-FLAG-03 Excused (leave) is neutral, not red',
        (tester) async {
      final icon = await pumpPill(tester, 'Excused');
      expect(icon.icon, Icons.remove_circle_outline);
      expect(icon.color, isNot(C.red));
    });
  });
}
