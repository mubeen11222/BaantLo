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
      if (error.code == '23P01') {
        return 'These dates overlap with an existing booking.';
      }
      if (error.code == 'PGRST202' && error.message.contains('remove_listing')) {
        return 'Safe removal is unavailable until database update 006 is installed. You can pause this listing instead.';
      }
      if (error.code == '42501') {
        return 'Permission denied (42501): ${error.message}. Run supabase/migrations/005_fix_permissions_and_seed.sql in Supabase SQL Editor.';
      }
      if (error.code == '23505') {
        return 'This record already exists.';
      }
      if (error.code == '23503') {
        return 'Account profile is missing in database. Please log out, log back in, and try again.';
      }
      if (error.code == 'PGRST204' || error.code == '42703') {
        return 'Database schema is missing a column. Please run the latest SQL migration in Supabase SQL Editor. (${error.message})';
      }
      return error.message;
    }
    if (error is StorageException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('row-level security') || error.statusCode == '403') {
        return 'Storage upload blocked by RLS policy. Run migration 002_storage_listing_images.sql in Supabase SQL Editor.';
      }
      if (msg.contains('bucket not found') || error.statusCode == '404') {
        return 'Storage bucket "listing-images" not found. Run migration 002_storage_listing_images.sql in Supabase SQL Editor.';
      }
      if (error.statusCode == '413' || msg.contains('too large')) {
        return 'Image file is too large. Please select a smaller image.';
      }
      return error.message;
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
