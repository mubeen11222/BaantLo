import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class StorageService {
  static const String bucketName = 'listing-images';
  final SupabaseClient _client = SupabaseService.client;
  final ImagePicker _picker = ImagePicker();

  Future<List<XFile>> pickListingImages({int maxImages = 4}) async {
    final files = await _picker.pickMultiImage(
      imageQuality: 80,
      maxWidth: 1280,
    );
    if (files.length <= maxImages) return files;
    return files.sublist(0, maxImages);
  }

  Future<XFile?> pickSingleImage() async {
    return _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1024,
    );
  }

  /// Uploads an image into `<userId>/<timestamp>_<name>` so storage RLS
  /// ensures users can only write/delete inside their own folder.
  Future<String> uploadListingImage(XFile file) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) {
      throw const AuthException('Please sign in to upload images.');
    }

    final bytes = await file.readAsBytes();
    final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}_$safeName';

    try {
      await _client.storage.from(bucketName).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: _inferMimeType(safeName),
              upsert: false,
            ),
          );
    } on StorageException catch (e) {
      if (e.message.toLowerCase().contains('bucket not found') ||
          e.statusCode == '404') {
        throw const StorageException(
          'Storage bucket "$bucketName" not found. Run the SQL migration in Supabase SQL Editor to create it.',
        );
      }
      rethrow;
    }

    return _client.storage.from(bucketName).getPublicUrl(path);
  }

  Future<List<String>> uploadListingImages(List<XFile> files) async {
    final urls = <String>[];
    for (final file in files) {
      final url = await uploadListingImage(file);
      urls.add(url);
    }
    return urls;
  }

  Future<String> uploadAvatarImage(XFile file) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) {
      throw const AuthException('Please sign in to upload an avatar.');
    }

    final bytes = await file.readAsBytes();
    final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path =
        '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}_$safeName';

    try {
      await _client.storage.from(bucketName).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: _inferMimeType(safeName),
              upsert: false,
            ),
          );
    } on StorageException catch (e) {
      if (e.message.toLowerCase().contains('bucket not found') ||
          e.statusCode == '404') {
        throw const StorageException(
          'Storage bucket "$bucketName" not found. Run the SQL migration in Supabase SQL Editor to create it.',
        );
      }
      rethrow;
    }

    return _client.storage.from(bucketName).getPublicUrl(path);
  }

  String _inferMimeType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
