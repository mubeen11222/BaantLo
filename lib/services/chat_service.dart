import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import 'supabase_service.dart';

class ChatService {
  final SupabaseClient _client = SupabaseService.client;

  Future<List<ChatThread>> fetchMyChats() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return [];

    final rows = await _client
        .from('chats')
        .select(
          '*, items:item_id(title), renter:renter_id(full_name, phone), owner:owner_id(full_name, phone)',
        )
        .or('renter_id.eq.$uid,owner_id.eq.$uid')
        .order('last_message_at', ascending: false);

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
          renterId: renterId,
          ownerId: ownerId,
          contactName: (otherProfile?['full_name'] ?? 'BaantLo User').toString(),
          whatsapp: (otherProfile?['phone'] ?? '+92 300 0000000').toString(),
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

    final existing = await _client
        .from('chats')
        .select(
          '*, items:item_id(title), renter:renter_id(full_name, phone), owner:owner_id(full_name, phone)',
        )
        .eq('item_id', item.id)
        .eq('renter_id', uid)
        .eq('owner_id', item.ownerId)
        .maybeSingle();

    final Map<String, dynamic> row;
    if (existing != null) {
      row = existing;
    } else {
      row = await _client
          .from('chats')
          .insert({
            'item_id': item.id,
            'renter_id': uid,
            'owner_id': item.ownerId,
            'last_message': '',
            'last_message_at': DateTime.now().toUtc().toIso8601String(),
          })
          .select(
            '*, items:item_id(title), renter:renter_id(full_name, phone), owner:owner_id(full_name, phone)',
          )
          .single();
    }

    final ownerProfile = row['owner'] as Map<String, dynamic>?;
    final itemMap = row['items'] as Map<String, dynamic>?;
    final chatId = row['id'].toString();
    final msgs = await fetchMessages(chatId);

    return ChatThread(
      id: chatId,
      itemId: item.id,
      itemTitle: (itemMap?['title'] ?? item.title).toString(),
      renterId: uid,
      ownerId: item.ownerId,
      contactName: (ownerProfile?['full_name'] ?? item.owner).toString(),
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
