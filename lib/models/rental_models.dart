import '../data/listing_photos.dart';

class RentalCategory {
  final String id;
  final String name;
  final String emoji;

  const RentalCategory({
    required this.id,
    required this.name,
    required this.emoji,
  });
}

class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String sector;
  final String? avatarUrl;
  final double rating;
  final DateTime? createdAt;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.sector,
    this.avatarUrl,
    this.rating = 5.0,
    this.createdAt,
  });

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    final letters = parts.where((p) => p.isNotEmpty).map((p) => p[0]).join();
    if (letters.isEmpty) return 'U';
    return letters.length >= 2
        ? letters.substring(0, 2).toUpperCase()
        : letters.toUpperCase();
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id']?.toString() ?? '',
      fullName:
          (map['full_name'] ?? map['name'] ?? 'BaantLo User').toString(),
      email: (map['email'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      sector: (map['sector'] ?? map['location'] ?? 'F-9, Islamabad').toString(),
      avatarUrl: map['avatar_url']?.toString(),
      rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
    );
  }
}

class RentalItem {
  final String id;
  final String ownerId;
  final String title;
  final String category;
  final int price;
  final String priceUnit;
  final double distance;
  final String sector;
  final double rating;
  final String owner;
  final String? ownerAvatarUrl;
  final String whatsapp;
  final String responseTime;
  final String condition;
  final String description;
  final String emoji;
  final List<String> imageUrls;
  final bool isAvailable;
  final double mapX;
  final double mapY;
  final double? latitude;
  final double? longitude;
  final bool isMine;

  const RentalItem({
    required this.id,
    this.ownerId = '',
    required this.title,
    required this.category,
    required this.price,
    this.priceUnit = 'day',
    required this.distance,
    required this.sector,
    required this.rating,
    required this.owner,
    this.ownerAvatarUrl,
    required this.whatsapp,
    required this.responseTime,
    required this.condition,
    required this.description,
    required this.emoji,
    this.imageUrls = const [],
    this.isAvailable = true,
    required this.mapX,
    required this.mapY,
    this.latitude,
    this.longitude,
    required this.isMine,
  });

  String get ownerInitials {
    final parts = owner.trim().split(RegExp(r'\s+'));
    final letters = parts.where((p) => p.isNotEmpty).map((p) => p[0]).join();
    if (letters.isEmpty) return 'B';
    return letters.length >= 2
        ? letters.substring(0, 2).toUpperCase()
        : letters.toUpperCase();
  }

  /// Genuine owner-uploaded photo URLs (excludes legacy/stock asset paths).
  List<String> get ownerImageUrls => ownerPhotos(imageUrls);

  /// Catalog reference photo key used only when the owner has not uploaded photos.
  String? get referencePhotoKey =>
      ownerImageUrls.isEmpty ? referencePhoto(title, category) : null;

  /// Whether the displayed image is a curated reference photo rather than an owner upload.
  bool get usesReferencePhoto => referencePhotoKey != null;

  /// Attribution metadata when displaying a curated reference photo.
  PhotoCredit? get referencePhotoCredit =>
      referencePhotoKey == null ? null : photoCredits[referencePhotoKey];

  /// Ordered photos to display: genuine owner uploads first, then a matched
  /// catalog reference photo, or empty (which triggers an item-specific icon).
  List<String> get displayImageUrls {
    final owned = ownerImageUrls;
    if (owned.isNotEmpty) return owned;
    final refKey = referencePhotoKey;
    if (refKey != null) return [photoAsset(refKey)];
    return const [];
  }

  String? get primaryImageUrl => displayImageUrls.firstOrNull;

  factory RentalItem.fromMap(
    Map<String, dynamic> map, {
    String? currentUserId,
    String? fallbackEmoji,
  }) {
    final ownerProfile = map['profiles'] is Map<String, dynamic>
        ? map['profiles'] as Map<String, dynamic>
        : null;
    final ownerId = map['owner_id']?.toString() ?? '';
    final rawUrls = map['image_urls'];
    final urls = rawUrls is List
        ? rawUrls.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    return RentalItem(
      id: map['id']?.toString() ?? '',
      ownerId: ownerId,
      title: (map['title'] ?? '').toString(),
      category: (map['category'] ?? 'tools').toString(),
      price: (map['price'] as num?)?.round() ?? 0,
      priceUnit: (map['price_unit'] ?? 'day').toString(),
      distance: (map['distance'] as num?)?.toDouble() ?? 0.8,
      sector: (map['location'] ?? map['sector'] ?? 'Islamabad').toString(),
      rating: (map['rating'] as num?)?.toDouble() ?? 4.8,
      owner: (ownerProfile?['full_name'] ??
              ownerProfile?['name'] ??
              map['owner_name'] ??
              'BaantLo Member')
          .toString(),
      ownerAvatarUrl: ownerProfile?['avatar_url']?.toString(),
      whatsapp: currentUserId == null ? '' : (ownerProfile?['phone'] ?? '').toString(),
      responseTime: (map['response_time'] ?? '').toString(),
      condition: (map['condition'] ?? 'Good').toString(),
      description: (map['description'] ?? '').toString(),
      emoji: (map['emoji'] ?? fallbackEmoji ?? '📦').toString(),
      imageUrls: urls,
      isAvailable: map['is_available'] as bool? ?? true,
      mapX: (map['map_x'] as num?)?.toDouble() ?? 50.0,
      mapY: (map['map_y'] as num?)?.toDouble() ?? 50.0,
      latitude: (map['latitude'] ?? map['lat']) is num
          ? ((map['latitude'] ?? map['lat']) as num).toDouble()
          : double.tryParse((map['latitude'] ?? map['lat'])?.toString() ?? ''),
      longitude: (map['longitude'] ?? map['lng']) is num
          ? ((map['longitude'] ?? map['lng']) as num).toDouble()
          : double.tryParse((map['longitude'] ?? map['lng'])?.toString() ?? ''),
      isMine: currentUserId != null && currentUserId == ownerId,
    );
  }
}

class BookingRecord {
  final String id;
  final String itemId;
  final String itemTitle;
  final String itemCategory;
  final String itemEmoji;
  final List<String> itemImageUrls;
  final String renterId;
  final String renterName;
  final String ownerId;
  final String ownerName;
  final DateTime startDate;
  final DateTime endDate;
  final int totalPrice;
  final String status;
  final DateTime? createdAt;

  const BookingRecord({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    this.itemCategory = '',
    required this.itemEmoji,
    this.itemImageUrls = const [],
    required this.renterId,
    required this.renterName,
    required this.ownerId,
    required this.ownerName,
    required this.startDate,
    required this.endDate,
    required this.totalPrice,
    required this.status,
    this.createdAt,
  });

  int get days => endDate.difference(startDate).inDays + 1;

  String? get primaryImageUrl {
    final owned = ownerPhotos(itemImageUrls);
    if (owned.isNotEmpty) return owned.first;
    final refKey = referencePhoto(itemTitle, itemCategory);
    if (refKey != null) return photoAsset(refKey);
    return null;
  }

  factory BookingRecord.fromMap(Map<String, dynamic> map) {
    final item = map['items'] is Map<String, dynamic>
        ? map['items'] as Map<String, dynamic>
        : null;
    final renter = map['renter'] is Map<String, dynamic>
        ? map['renter'] as Map<String, dynamic>
        : null;
    final owner = map['owner'] is Map<String, dynamic>
        ? map['owner'] as Map<String, dynamic>
        : null;
    final rawUrls = item?['image_urls'];
    final urls = rawUrls is List
        ? rawUrls.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    return BookingRecord(
      id: map['id']?.toString() ?? '',
      itemId: map['item_id']?.toString() ?? '',
      itemTitle: (item?['title'] ?? map['item_title'] ?? 'Rental Item').toString(),
      itemCategory: (item?['category'] ?? map['item_category'] ?? '').toString(),
      itemEmoji: (item?['emoji'] ?? '📦').toString(),
      itemImageUrls: urls,
      renterId: map['renter_id']?.toString() ?? '',
      renterName: (renter?['full_name'] ?? renter?['name'] ?? 'Renter').toString(),
      ownerId: map['owner_id']?.toString() ?? '',
      ownerName: (owner?['full_name'] ?? owner?['name'] ?? 'Owner').toString(),
      startDate: DateTime.tryParse(map['start_date']?.toString() ?? '') ??
          DateTime.now(),
      endDate: DateTime.tryParse(map['end_date']?.toString() ?? '') ??
          DateTime.now(),
      totalPrice: (map['total_price'] as num?)?.round() ?? 0,
      status: (map['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final bool isMe;
  final String text;
  final String time;
  final bool isRead;

  const ChatMessage({
    this.id = '',
    this.senderId = '',
    required this.isMe,
    required this.text,
    required this.time,
    this.isRead = false,
  });

  factory ChatMessage.fromMap(
    Map<String, dynamic> map, {
    required String currentUserId,
  }) {
    final senderId = map['sender_id']?.toString() ?? '';
    final createdAt = DateTime.tryParse(map['created_at']?.toString() ?? '');
    return ChatMessage(
      id: map['id']?.toString() ?? '',
      senderId: senderId,
      isMe: senderId == currentUserId,
      text: (map['content'] ?? map['body'] ?? '').toString(),
      time: createdAt != null ? formatTimeShort(createdAt.toLocal()) : 'Now',
      isRead: map['is_read'] as bool? ?? false,
    );
  }
}

class ChatThread {
  final String id;
  final String itemId;
  final String itemTitle;
  final String itemCategory;
  final int itemPrice;
  final String itemPriceUnit;
  final String itemLocation;
  final String itemEmoji;
  final List<String> itemImageUrls;
  final String renterId;
  final String ownerId;
  final String contactId;
  final String contactName;
  final String? contactAvatarUrl;
  final String contactSector;
  final double contactRating;
  final String whatsapp;
  int unread;
  String time;
  String lastMessage;
  final List<ChatMessage> messages;

  ChatThread({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    this.itemCategory = '',
    this.itemPrice = 0,
    this.itemPriceUnit = 'day',
    this.itemLocation = '',
    this.itemEmoji = '📦',
    this.itemImageUrls = const [],
    this.renterId = '',
    this.ownerId = '',
    this.contactId = '',
    required this.contactName,
    this.contactAvatarUrl,
    this.contactSector = '',
    this.contactRating = 5.0,
    required this.whatsapp,
    required this.unread,
    required this.time,
    this.lastMessage = '',
    required this.messages,
  });

  String get contactInitials {
    final parts = contactName.trim().split(RegExp(r'\s+'));
    final letters = parts.where((p) => p.isNotEmpty).map((p) => p[0]).join();
    if (letters.isEmpty) return 'B';
    return letters.length >= 2
        ? letters.substring(0, 2).toUpperCase()
        : letters.toUpperCase();
  }

  String? get primaryItemImageUrl {
    final owned = ownerPhotos(itemImageUrls);
    if (owned.isNotEmpty) return owned.first;
    final refKey = referencePhoto(itemTitle, itemCategory);
    if (refKey != null) return photoAsset(refKey);
    return null;
  }
}

class ActiveRental {
  final String id;
  final String itemId;
  final String title;
  final int days;
  final int total;
  final String status;
  final String owner;
  final String emoji;

  const ActiveRental({
    required this.id,
    required this.itemId,
    required this.title,
    required this.days,
    required this.total,
    required this.status,
    required this.owner,
    required this.emoji,
  });
}

String formatPKR(int amount) {
  final str = amount.toString();
  final buffer = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    final remaining = str.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(str[i]);
  }
  return 'Rs ${buffer.toString()}';
}

String formatTimeShort(DateTime dt) {
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final min = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  return '$hour12:$min $period';
}

String formatDateShort(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${dt.day} ${months[dt.month - 1]}';
}
