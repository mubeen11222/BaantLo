import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class StorageService {
  static const String bucketName = 'listing-images';
  final SupabaseClient _client = SupabaseService.client;
  final ImagePicker _picker = ImagePicker();

  Future<List<XFile>> pickListingImages({int maxImages = 4}) async {
    if (maxImages <= 0) return const [];
    final files = await _picker.pickMultiImage(
      imageQuality: 80,
      maxWidth: 1280,
      limit: maxImages > 1 ? maxImages : null,
    );
    if (files.length <= maxImages) return files;
    return files.sublist(0, maxImages);
  }

  Future<XFile?> pickSingleImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    return _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1280,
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
    if (bytes.isEmpty) {
      throw const StorageException('Selected image is empty. Please pick another photo.');
    }

    final mimeType = _inferMimeType(file);
    final rawName = file.name.trim().isEmpty ? 'photo.jpg' : file.name.trim();
    var safeName = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (!safeName.contains('.')) {
      safeName = '$safeName${_extensionForMime(mimeType)}';
    }
    final path = '$userId/${DateTime.now().microsecondsSinceEpoch}_$safeName';

    try {
      await _client.storage.from(bucketName).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: mimeType,
              upsert: true,
            ),
          );
    } on StorageException catch (e) {
      if (e.message.toLowerCase().contains('bucket not found') ||
          e.statusCode == '404') {
        throw const StorageException(
          'Storage bucket "$bucketName" not found. Run migration 002_storage_listing_images.sql in Supabase SQL Editor.',
        );
      }
      if (e.message.toLowerCase().contains('row-level security') ||
          e.statusCode == '403') {
        throw const StorageException(
          'Image upload denied by Storage RLS. Run migration 002_storage_listing_images.sql in Supabase SQL Editor.',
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
    if (bytes.isEmpty) {
      throw const StorageException('Selected image is empty. Please pick another photo.');
    }

    final mimeType = _inferMimeType(file);
    final rawName = file.name.trim().isEmpty ? 'avatar.jpg' : file.name.trim();
    var safeName = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (!safeName.contains('.')) {
      safeName = '$safeName${_extensionForMime(mimeType)}';
    }
    final path =
        '$userId/avatar_${DateTime.now().microsecondsSinceEpoch}_$safeName';

    try {
      await _client.storage.from(bucketName).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: mimeType,
              upsert: true,
            ),
          );
    } on StorageException catch (e) {
      if (e.message.toLowerCase().contains('bucket not found') ||
          e.statusCode == '404') {
        throw const StorageException(
          'Storage bucket "$bucketName" not found. Run migration 002_storage_listing_images.sql in Supabase SQL Editor.',
        );
      }
      if (e.message.toLowerCase().contains('row-level security') ||
          e.statusCode == '403') {
        throw const StorageException(
          'Avatar upload denied by Storage RLS. Run migration 002_storage_listing_images.sql in Supabase SQL Editor.',
        );
      }
      rethrow;
    }

    return _client.storage.from(bucketName).getPublicUrl(path);
  }

  String _inferMimeType(XFile file) {
    final provided = file.mimeType?.toLowerCase().trim();
    if (provided != null &&
        (provided == 'image/jpeg' ||
            provided == 'image/png' ||
            provided == 'image/webp' ||
            provided == 'image/gif')) {
      return provided;
    }

    final lower = file.name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  String _extensionForMime(String mimeType) {
    switch (mimeType) {
      case 'image/png':
        return '.png';
      case 'image/webp':
        return '.webp';
      case 'image/gif':
        return '.gif';
      default:
        return '.jpg';
    }
  }
}
