import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService({SupabaseClient? client}) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  // Lazy getter: only accesses Supabase.instance when a method is actually called
  SupabaseClient get _supabase => _injectedClient ?? Supabase.instance.client;

  Future<AuthResponse> signIn(String email, String password) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<AuthResponse> signUp(String email, String password) async {
    return await _supabase.auth.signUp(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  Future<Map<String, dynamic>?> fetchCurrentStaffProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    final data = await _supabase
        .from('staff_profiles')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

    return data;
  }
}
