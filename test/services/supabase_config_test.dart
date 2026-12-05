import 'package:edusync/services/supabase_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SupabaseConfig (NFR-02 zero-secret build)', () {
    test('defaults to unconfigured when no --dart-define keys are passed', () {
      expect(SupabaseConfig.url, isEmpty);
      expect(SupabaseConfig.publishableKey, isEmpty);
      expect(SupabaseConfig.isConfigured, isFalse);
    });

    test('initialize returns false cleanly without throwing when unconfigured',
        () async {
      final result = await SupabaseConfig.initialize();
      expect(result, isFalse);
    });
  });
}
