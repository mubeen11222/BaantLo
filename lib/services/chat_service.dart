import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import 'supabase_service.dart';

class ChatService {
  final SupabaseClient _client = SupabaseService.client;

  static const String _richChatSelect =
      '*, items:item_id(title, category, price, price_unit, location, emoji, image_urls), '
      'renter:renter_id(full_name, phone, sector, avatar_url), '
      'owner:owner_id(full_name, phone, sector, avatar_url)';

  static const String _minimalChatSelect =
      '*, items:item_id(title), '
      'renter:renter_id(full_name, phone, avatar_url), '
      'owner:owner_id(full_name, phone, avatar_url)';

  static const String _bareChatSelect =
      '*, items:item_id(title), renter:renter_id(full_name, phone), owner:owner_id(full_name, phone)';

  List<String> _parseUrls(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }
    return const [];
  }

  Future<List<ChatThread>> fetchMyChats() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return [];

    dynamic rows;
    const selects = [_richChatSelect, _minimalChatSelect, _bareChatSelect];
    for (var i = 0; i < selects.length; i++) {
      try {
        rows = await _client
            .from('chats')
            .select(selects[i])
            .or('renter_id.eq.$uid,owner_id.eq.$uid')
            .order('last_message_at', ascending: false);
        break;
      } on PostgrestException catch (e) {
        final isSchemaFallback =
            e.code == 'PGRST204' || e.code == '42703' || e.code == '42501';
        if (!isSchemaFallback || i == selects.length - 1) rethrow;
      }
    }

    final threads = <ChatThread>[];
    for (final raw in (rows as List)) {
      final row = raw as Map<String, dynamic>;
      final chatId = row['id'].toString();
      final renterId = row['renter_id']?.toString() ?? '';
      final ownerId = row['owner_id']?.toString() ?? '';
      final isRenter = uid == renterId;

      final otherProfile = isRenter
          ? (row['owner'] as Map<String, dynamic>?)
          : (row['renter'] as Map<String, dynamic>?);
      final itemMap = row['items'] as Map<String, dynamic>?;

      // Count unread messages sent by the other participant
      final unreadRows = await _client
          .from('messages')
          .select('id')
          .eq('chat_id', chatId)
          .neq('sender_id', uid)
          .eq('is_read', false);

      final lastAt =
          DateTime.tryParse(row['last_message_at']?.toString() ?? '');

      threads.add(
        ChatThread(
          id: chatId,
          itemId: row['item_id']?.toString() ?? '',
          itemTitle: (itemMap?['title'] ?? 'Rental Item').toString(),
          itemCategory: (itemMap?['category'] ?? '').toString(),
          itemPrice: (itemMap?['price'] as num?)?.round() ?? 0,
          itemPriceUnit: (itemMap?['price_unit'] ?? 'day').toString(),
          itemLocation: (itemMap?['location'] ?? '').toString(),
          itemEmoji: (itemMap?['emoji'] ?? '📦').toString(),
          itemImageUrls: _parseUrls(itemMap?['image_urls']),
          renterId: renterId,
          ownerId: ownerId,
          contactId: isRenter ? ownerId : renterId,
          contactName: (otherProfile?['full_name'] ?? 'BaantLo User').toString(),
          contactAvatarUrl: otherProfile?['avatar_url']?.toString(),
          contactSector: (otherProfile?['sector'] ?? '').toString(),
          contactRating: (otherProfile?['rating'] as num?)?.toDouble() ?? 5.0,
          whatsapp: (otherProfile?['phone'] ?? '').toString(),
          unread: (unreadRows as List).length,
          time: lastAt != null ? formatTimeShort(lastAt.toLocal()) : 'Now',
          lastMessage: (row['last_message'] ?? '').toString(),
          messages: [],
        ),
      );
    }
    return threads;
  }

  Future<ChatThread> getOrCreateChat({
    required RentalItem item,
  }) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to message the owner.');
    }
    if (item.ownerId == uid) {
      throw Exception('You cannot start a chat with yourself.');
    }

    Map<String, dynamic>? existing;
    const selects = [_richChatSelect, _minimalChatSelect, _bareChatSelect];
    for (var i = 0; i < selects.length; i++) {
      try {
        existing = await _client
            .from('chats')
            .select(selects[i])
            .eq('item_id', item.id)
            .eq('renter_id', uid)
            .eq('owner_id', item.ownerId)
            .maybeSingle();
        break;
      } on PostgrestException catch (e) {
        final isSchemaFallback =
            e.code == 'PGRST204' || e.code == '42703' || e.code == '42501';
        if (!isSchemaFallback || i == selects.length - 1) rethrow;
      }
    }

    late final Map<String, dynamic> row;
    if (existing != null) {
      row = existing;
    } else {
      Map<String, dynamic>? inserted;
      for (var i = 0; i < selects.length; i++) {
        try {
          inserted = await _client
              .from('chats')
              .insert({
                'item_id': item.id,
                'renter_id': uid,
                'owner_id': item.ownerId,
                'last_message': '',
                'last_message_at': DateTime.now().toUtc().toIso8601String(),
              })
              .select(selects[i])
              .single();
          break;
        } on PostgrestException catch (e) {
          final isSchemaFallback =
              e.code == 'PGRST204' || e.code == '42703' || e.code == '42501';
          if (!isSchemaFallback || i == selects.length - 1) rethrow;
        }
      }
      row = inserted!;
    }

    final ownerProfile = row['owner'] as Map<String, dynamic>?;
    final itemMap = row['items'] as Map<String, dynamic>?;
    final chatId = row['id'].toString();
    final msgs = await fetchMessages(chatId);

    return ChatThread(
      id: chatId,
      itemId: item.id,
      itemTitle: (itemMap?['title'] ?? item.title).toString(),
      itemCategory: (itemMap?['category'] ?? item.category).toString(),
      itemPrice: (itemMap?['price'] as num?)?.round() ?? item.price,
      itemPriceUnit: (itemMap?['price_unit'] ?? item.priceUnit).toString(),
      itemLocation: (itemMap?['location'] ?? item.sector).toString(),
      itemEmoji: (itemMap?['emoji'] ?? item.emoji).toString(),
      itemImageUrls: _parseUrls(itemMap?['image_urls']).isNotEmpty
          ? _parseUrls(itemMap?['image_urls'])
          : item.imageUrls,
      renterId: uid,
      ownerId: item.ownerId,
      contactId: item.ownerId,
      contactName: (ownerProfile?['full_name'] ?? item.owner).toString(),
      contactAvatarUrl: ownerProfile?['avatar_url']?.toString(),
      contactSector: (ownerProfile?['sector'] ?? '').toString(),
      contactRating: (ownerProfile?['rating'] as num?)?.toDouble() ?? 5.0,
      whatsapp: (ownerProfile?['phone'] ?? item.whatsapp).toString(),
      unread: 0,
      time: 'Now',
      lastMessage: msgs.isNotEmpty ? msgs.last.text : '',
      messages: msgs,
    );
  }

  Future<List<ChatMessage>> fetchMessages(String chatId) async {
    final uid = SupabaseService.currentUserId ?? '';
    final rows = await _client
        .from('messages')
        .select()
        .eq('chat_id', chatId)
        .order('created_at', ascending: true);

    return (rows as List)
        .map((m) => ChatMessage.fromMap(
              m as Map<String, dynamic>,
              currentUserId: uid,
            ))
        .toList();
  }

  Future<ChatMessage> sendMessage({
    required String chatId,
    required String content,
  }) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to send messages.');
    }

    final trimmed = content.trim();
    final inserted = await _client
        .from('messages')
        .insert({
          'chat_id': chatId,
          'sender_id': uid,
          'content': trimmed,
          'is_read': false,
        })
        .select()
        .single();

    await _client.from('chats').update({
      'last_message': trimmed,
      'last_message_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', chatId);

    return ChatMessage.fromMap(inserted, currentUserId: uid);
  }

  Future<void> markChatAsRead(String chatId) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return;

    await _client
        .from('messages')
        .update({'is_read': true})
        .eq('chat_id', chatId)
        .neq('sender_id', uid)
        .eq('is_read', false);
  }

  RealtimeChannel subscribeToMessages({
    required String chatId,
    required void Function(ChatMessage message) onNewMessage,
  }) {
    final uid = SupabaseService.currentUserId ?? '';
    final channel = _client.channel('chat:$chatId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'chat_id',
            value: chatId,
          ),
          callback: (payload) {
            final record = payload.newRecord;
            if (record.isEmpty) return;
            onNewMessage(ChatMessage.fromMap(record, currentUserId: uid));
          },
        )
        .subscribe();
    return channel;
  }

  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}
