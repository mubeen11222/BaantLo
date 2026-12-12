import 'package:supabase_flutter/supabase_flutter.dart';

/// Shared Supabase client accessor and user-friendly error formatting.
class SupabaseService {
  SupabaseService._();

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser => client.auth.currentUser;

  static String? get currentUserId => client.auth.currentUser?.id;

  static bool get isAuthenticated => client.auth.currentSession != null;

  static String formatError(Object error) {
    if (error is AuthException) {
      return error.message;
    }
    if (error is PostgrestException) {
      if (error.code == '42501') {
        return 'Permission denied. Please sign in or check database policies.';
      }
      if (error.code == '23505') {
        return 'This record already exists.';
      }
      return error.message;
    }
    if (error is StorageException) {
      return error.message;
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
