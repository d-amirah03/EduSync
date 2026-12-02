// Unit tests for the date and time formatters used on the station
// clock and staff screens (FR-03, FR-11).
import 'package:flutter_test/flutter_test.dart';
import 'package:edusync/screens/staff/station_screen.dart';
import 'package:edusync/screens/staff/teacher_screens.dart';

void main() {
  group('fmtTime (station clock)', () {
    test('uses a 12-hour clock with AM and PM', () {
      expect(fmtTime(DateTime(2026, 12, 1, 6, 42)), '6:42 AM');
      expect(fmtTime(DateTime(2026, 12, 1, 13, 7)), '1:07 PM');
      expect(fmtTime(DateTime(2026, 12, 1, 23, 59)), '11:59 PM');
    });

    test('shows 12 for midnight and noon', () {
      expect(fmtTime(DateTime(2026, 12, 1, 0, 5)), '12:05 AM');
      expect(fmtTime(DateTime(2026, 12, 1, 12, 0)), '12:00 PM');
    });
  });

  group('fmtDate (station header)', () {
    test('writes the full weekday and month', () {
      expect(fmtDate(DateTime(2026, 12, 1)), 'Tuesday, 1 December 2026');
      expect(fmtDate(DateTime(2026, 10, 12)), 'Monday, 12 October 2026');
    });
  });

  group('shortDate (staff history)', () {
    test('writes a short weekday, day and month', () {
      expect(shortDate(DateTime(2026, 10, 12)), 'Mon 12 Oct');
      expect(shortDate(DateTime(2026, 10, 1)), 'Thu 1 Oct');
    });
  });
}
