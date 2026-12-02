import 'package:supabase_flutter/supabase_flutter.dart';

/// Central Supabase configuration for EduSync (NFR-02: zero hardcoded secrets).
///
/// Pass credentials at build/run time using `--dart-define`:
/// ```bash
/// flutter run \
///   --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
///   --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
/// ```
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  /// Returns true when both Supabase URL and Publishable Key are provided.
  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  static bool _initialized = false;

  /// Initializes the Supabase Flutter SDK once. Safe to call in `main()`.
  /// When credentials are not supplied (e.g. offline widget tests), it skips
  /// initialization cleanly instead of throwing.
  static Future<bool> initialize() async {
    if (_initialized) return true;
    if (!isConfigured) return false;

    await Supabase.initialize(
      url: url,
      anonKey: publishableKey,
    );
    _initialized = true;
    return true;
  }

  /// Active Supabase client. Only access when [isConfigured] and [initialize]
  /// have succeeded.
  static SupabaseClient get client => Supabase.instance.client;
}
