import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import 'supabase_service.dart';

class AuthService {
  final SupabaseClient _client = SupabaseService.client;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  User? get currentUser => _client.auth.currentUser;

  bool get isAuthenticated => _client.auth.currentSession != null;

  Future<AuthResponse> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': name.trim()},
    );

    // If session is active immediately (e.g. email autoconfirm enabled),
    // safely ensure profile row exists without duplicating.
    if (response.user != null && response.session != null) {
      await ensureProfileExists(
        userId: response.user!.id,
        fullName: name.trim(),
        email: email.trim(),
      );
    }

    return response;
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    if (response.user != null) {
      final metaName =
          response.user!.userMetadata?['full_name']?.toString() ?? 'BaantLo User';
      await ensureProfileExists(
        userId: response.user!.id,
        fullName: metaName,
        email: response.user!.email ?? email.trim(),
      );
    }

    return response;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Ensures a profile row exists for [userId] without overwriting existing data
  /// or failing signup if a database trigger already created the profile.
  Future<void> ensureProfileExists({
    required String userId,
    required String fullName,
    required String email,
  }) async {
    try {
      final existing = await _client
          .from('profiles')
          .select('id')
          .eq('id', userId)
          .maybeSingle();

      if (existing == null) {
        await _client.from('profiles').upsert(
          {
            'id': userId,
            'full_name': fullName,
            'email': email,
            'sector': 'F-9, Islamabad',
          },
          onConflict: 'id',
          ignoreDuplicates: true,
        );
      }
    } catch (_) {
      // Do not fail authentication if a DB trigger already created the row
      // or if optional profile columns are pending migration.
    }
  }

  Future<UserProfile?> fetchCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final data = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (data == null) {
      final fallbackName =
          user.userMetadata?['full_name']?.toString() ?? 'BaantLo Member';
      await ensureProfileExists(
        userId: user.id,
        fullName: fallbackName,
        email: user.email ?? '',
      );
      return UserProfile(
        id: user.id,
        fullName: fallbackName,
        email: user.email ?? '',
        phone: '',
        sector: 'F-9, Islamabad',
      );
    }

    return UserProfile.fromMap(data);
  }

  Future<UserProfile> updateProfile({
    required String fullName,
    required String phone,
    String? sector,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw const AuthException('You must be logged in to update your profile.');
    }

    final updates = <String, dynamic>{
      'full_name': fullName.trim(),
      'phone': phone.trim(),
      if (sector != null && sector.trim().isNotEmpty) 'sector': sector.trim(),
      'avatar_url': ?avatarUrl,
    };
    if (clearAvatar) {
      updates['avatar_url'] = null;
    }

    final updated = await _client
        .from('profiles')
        .update(updates)
        .eq('id', user.id)
        .select()
        .single();

    return UserProfile.fromMap(updated);
  }
}
