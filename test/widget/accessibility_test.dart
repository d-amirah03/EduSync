// SUS-T01 (NFR-SUS-01 [SDG 4.a]): WCAG 2.2 AA checks on primary flows,
// in light and dark mode, at 100% and 200% text (SDS 9.3).
// Run on main before the a11y fix = "Before"; after the fix = "After".
import 'package:edusync/core/theme.dart';
import 'package:edusync/main.dart';
import 'package:edusync/screens/desktop/desktop_screens.dart';
import 'package:edusync/screens/staff/station_screen.dart';
import 'package:edusync/screens/staff/teacher_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void phone(WidgetTester tester, {double textScale = 1.0}) {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  void useMode(ThemeMode mode) {
    themeMode.value = mode;
    addTearDown(() {
      themeMode.value = ThemeMode.light;
      C.dark = false;
    });
  }

  Future<void> pumpPage(WidgetTester tester, Widget page, bool dark) async {
    C.dark = dark;
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(false),
      darkTheme: buildTheme(true),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(body: page),
    ));
    await tester.pump();
  }

  for (final dark in [false, true]) {
    final m = dark ? 'dark' : 'light';

    testWidgets('SUS-T01 sign-in ($m): 48 dp targets and labels',
        (tester) async {
      final handle = tester.ensureSemantics();
      phone(tester);
      useMode(dark ? ThemeMode.dark : ThemeMode.light);
      await tester.pumpWidget(const EduSyncApp());
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('SUS-T01 sign-in ($m): no overflow at 200% text',
        (tester) async {
      phone(tester, textScale: 2.0);
      useMode(dark ? ThemeMode.dark : ThemeMode.light);
      await tester.pumpWidget(const EduSyncApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('SUS-T01 scan ($m): 48 dp back button, labelled scan frame',
        (tester) async {
      final handle = tester.ensureSemantics();
      phone(tester);
      addTearDown(() => C.dark = false);
      await pumpPage(tester, const ScanScreen(checkingOut: false), dark);
      expect(find.bySemanticsLabel('Scan QR code'), findsWidgets);
      expect(find.byTooltip('Back'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('SUS-T01 scan ($m): no overflow at 200% text', (tester) async {
      phone(tester, textScale: 2.0);
      addTearDown(() => C.dark = false);
      await pumpPage(tester, const ScanScreen(checkingOut: false), dark);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SUS-T01 station ($m): QR has a spoken label', (tester) async {
      final handle = tester.ensureSemantics();
      phone(tester);
      addTearDown(() => C.dark = false);
      await pumpPage(tester, const StationScreen(), dark);
      expect(find.bySemanticsLabel(RegExp('QR')), findsWidgets);
      handle.dispose();
      await tester.pumpWidget(const SizedBox()); // stop the station timer
    });
  }

  testWidgets('SUS-T01 dashboard: status pill read as one label',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Center(child: statusPill('Late')))));
    expect(find.bySemanticsLabel('Status: Late'), findsOneWidget);
    handle.dispose();
  });

  // Text contrast is checked on the colour tokens themselves (WCAG 1.4.3 /
  // 1.4.11), so the result does not depend on fonts loading in the test.
  double ratio(Color a, Color b) {
    final l1 = a.computeLuminance(), l2 = b.computeLuminance();
    final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
    return (hi + 0.05) / (lo + 0.05);
  }

  for (final dark in [false, true]) {
    final m = dark ? 'dark' : 'light';
    test('SUS-T01 theme ($m): text >= 4.5:1, field border >= 3:1', () {
      C.dark = dark;
      addTearDown(() => C.dark = false);
      for (final bg in [C.bg, C.surface]) {
        expect(ratio(C.ink, bg), greaterThanOrEqualTo(4.5));
        expect(ratio(C.muted, bg), greaterThanOrEqualTo(4.5));
        expect(ratio(C.hint, bg), greaterThanOrEqualTo(4.5));
      }
      expect(ratio(C.field, C.bg), greaterThanOrEqualTo(3.0));
    });
  }
}
