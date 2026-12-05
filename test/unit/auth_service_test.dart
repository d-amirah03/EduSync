import 'dart:async';

import 'package:edusync/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeTransformBuilder extends Fake
    implements PostgrestTransformBuilder<Map<String, dynamic>?> {
  _FakeTransformBuilder(this._result);

  final Map<String, dynamic>? _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(Map<String, dynamic>? value) onValue, {
    Function? onError,
  }) {
    return Future<Map<String, dynamic>?>.value(_result)
        .then(onValue, onError: onError);
  }
}

class _FakeFilterBuilder extends Fake
    implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  _FakeFilterBuilder(this._onQuery, {this.eqColumn, this.eqValue});

  final Map<String, dynamic>? Function(String column, Object value) _onQuery;
  final String? eqColumn;
  final Object? eqValue;

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(
    String column,
    Object value,
  ) {
    return _FakeFilterBuilder(_onQuery, eqColumn: column, eqValue: value);
  }

  @override
  PostgrestTransformBuilder<Map<String, dynamic>?> maybeSingle() {
    return _FakeTransformBuilder(_onQuery(eqColumn ?? '', eqValue ?? ''));
  }
}

class _FakeQueryBuilder extends Fake implements SupabaseQueryBuilder {
  _FakeQueryBuilder(this._filterBuilder);

  final _FakeFilterBuilder _filterBuilder;

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([
    String columns = '*',
  ]) {
    return _filterBuilder;
  }
}

class _FakeGoTrueClient extends Fake implements GoTrueClient {
  User? fakeCurrentUser;
  String? lastSignInEmail;
  String? lastSignInPassword;
  String? lastSignUpEmail;
  String? lastSignUpPassword;
  int signOutCalls = 0;
  Exception? errorToThrow;

  @override
  User? get currentUser => fakeCurrentUser;

  @override
  Future<AuthResponse> signInWithPassword({
    String? email,
    String? phone,
    required String password,
    String? captchaToken,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastSignInEmail = email;
    lastSignInPassword = password;
    return AuthResponse(user: fakeCurrentUser);
  }

  @override
  Future<AuthResponse> signUp({
    String? email,
    String? phone,
    required String password,
    String? emailRedirectTo,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel channel = OtpChannel.sms,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastSignUpEmail = email;
    lastSignUpPassword = password;
    return AuthResponse(user: fakeCurrentUser);
  }

  @override
  Future<void> signOut({SignOutScope scope = SignOutScope.local}) async {
    signOutCalls++;
  }
}

class _FakeSupabaseClient extends Fake implements SupabaseClient {
  _FakeSupabaseClient(this._auth);

  final _FakeGoTrueClient _auth;
  String? lastTableQueried;
  String? lastEqColumn;
  Object? lastEqValue;
  Map<String, dynamic>? profileResponse;

  @override
  GoTrueClient get auth => _auth;

  @override
  SupabaseQueryBuilder from(String table) {
    lastTableQueried = table;
    return _FakeQueryBuilder(
      _FakeFilterBuilder((column, value) {
        lastEqColumn = column;
        lastEqValue = value;
        return profileResponse;
      }),
    );
  }
}

void main() {
  late _FakeGoTrueClient fakeAuth;
  late _FakeSupabaseClient fakeClient;
  late AuthService authService;

  const sampleUser = User(
    id: 'auth-uid-001',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-12-05T00:00:00Z',
  );

  setUp(() {
    fakeAuth = _FakeGoTrueClient();
    fakeClient = _FakeSupabaseClient(fakeAuth);
    authService = AuthService(client: fakeClient);
  });

  group('AuthService', () {
    test('signIn passes email and password to Supabase Auth', () async {
      fakeAuth.fakeCurrentUser = sampleUser;

      final response =
          await authService.signIn('zanibah@moe-dl.edu.my', 'secret123');

      expect(fakeAuth.lastSignInEmail, 'zanibah@moe-dl.edu.my');
      expect(fakeAuth.lastSignInPassword, 'secret123');
      expect(response.user?.id, 'auth-uid-001');
    });

    test('signIn rethrows AuthException on invalid credentials', () async {
      fakeAuth.errorToThrow = const AuthException('Invalid login credentials');

      expect(
        () => authService.signIn('wrong@moe-dl.edu.my', 'badpass'),
        throwsA(isA<AuthException>()),
      );
    });

    test('signUp passes email and password to Supabase Auth', () async {
      fakeAuth.fakeCurrentUser = sampleUser;

      final response =
          await authService.signUp('hafiz.it@gmail.com', 'AkpPass!2026');

      expect(fakeAuth.lastSignUpEmail, 'hafiz.it@gmail.com');
      expect(fakeAuth.lastSignUpPassword, 'AkpPass!2026');
      expect(response.user?.id, 'auth-uid-001');
    });

    test('signUp rethrows AuthException when registration fails', () async {
      fakeAuth.errorToThrow = const AuthException('User already registered');

      expect(
        () => authService.signUp('hafiz.it@gmail.com', 'AkpPass!2026'),
        throwsA(isA<AuthException>()),
      );
    });

    test('signOut delegates to Supabase Auth signOut', () async {
      await authService.signOut();

      expect(fakeAuth.signOutCalls, 1);
    });

    test('fetchCurrentStaffProfile returns null when no user is signed in',
        () async {
      fakeAuth.fakeCurrentUser = null;

      final profile = await authService.fetchCurrentStaffProfile();

      expect(profile, isNull);
      expect(fakeClient.lastTableQueried, isNull);
    });

    test('fetchCurrentStaffProfile queries users table by auth_user_id',
        () async {
      fakeAuth.fakeCurrentUser = sampleUser;
      fakeClient.profileResponse = {
        'id': 'u-01',
        'auth_user_id': 'auth-uid-001',
        'school_id': 'school-01',
        'full_name': 'Cikgu Zanibah',
        'role': 'teacher',
      };

      final profile = await authService.fetchCurrentStaffProfile();

      expect(fakeClient.lastTableQueried, 'users');
      expect(fakeClient.lastEqColumn, 'auth_user_id');
      expect(fakeClient.lastEqValue, 'auth-uid-001');
      expect(profile?['full_name'], 'Cikgu Zanibah');
      expect(profile?['school_id'], 'school-01');
    });

    test('fetchCurrentStaffProfile returns null when profile row is missing',
        () async {
      fakeAuth.fakeCurrentUser = sampleUser;
      fakeClient.profileResponse = null;

      final profile = await authService.fetchCurrentStaffProfile();

      expect(fakeClient.lastTableQueried, 'users');
      expect(profile, isNull);
    });
  });
}
