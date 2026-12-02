// Unit tests for the pure helpers in app_state.dart (FR-07, FR-11).
import 'package:flutter_test/flutter_test.dart';
import 'package:edusync/state/app_state.dart';

void main() {
  group('prefixNameMatch (FR-11)', () {
    test('matches the start of any word in the name', () {
      expect(prefixNameMatch('Cikgu Hafiz', 'haf'), isTrue);
      expect(prefixNameMatch('Cikgu Mei Ling', 'ling'), isTrue);
      expect(prefixNameMatch('Cikgu Hafiz', 'cikgu'), isTrue);
    });

    test('does not match text in the middle of a word', () {
      expect(prefixNameMatch('Cikgu Hafiz', 'fiz'), isFalse);
      expect(prefixNameMatch('Cikgu Hafiz', 'xyz'), isFalse);
    });

    test('ignores case and surrounding spaces', () {
      expect(prefixNameMatch('Cikgu Hafiz', 'HAF'), isTrue);
      expect(prefixNameMatch('Cikgu Hafiz', '  haf  '), isTrue);
    });

    test('an empty or blank query matches everyone', () {
      expect(prefixNameMatch('Cikgu Hafiz', ''), isTrue);
      expect(prefixNameMatch('Cikgu Hafiz', '   '), isTrue);
    });
  });

  group('formatMinutes (FR-07 rule times)', () {
    test('formats morning and afternoon rule times', () {
      expect(formatMinutes(6 * 60 + 50), '6:50 AM');
      expect(formatMinutes(12 * 60 + 50), '12:50 PM');
      expect(formatMinutes(16 * 60 + 30), '4:30 PM');
    });

    test('handles midnight and noon', () {
      expect(formatMinutes(0), '12:00 AM');
      expect(formatMinutes(12 * 60), '12:00 PM');
    });

    test('wraps values outside one day', () {
      expect(formatMinutes(24 * 60), '12:00 AM');
      expect(formatMinutes(-10), '11:50 PM');
    });
  });
}
