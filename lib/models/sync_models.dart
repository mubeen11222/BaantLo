/// High-level connectivity and synchronization state shown in the UI banner.
enum SyncUiStatus {
  online,
  offline,
  syncing,
  completed,
  failed,
}

/// Sync state for lightweight records stored locally in SQLite.
class ListingSyncStatus {
  ListingSyncStatus._();

  static const String synced = 'synced';
  static const String pendingCreate = 'pending_create';
  static const String pendingUpdate = 'pending_update';
  static const String pendingDelete = 'pending_delete';
  static const String failed = 'failed';
}

/// Sync state for the cached logged-in user profile.
class ProfileSyncStatus {
  ProfileSyncStatus._();

  static const String synced = 'synced';
  static const String pendingUpdate = 'pending_update';
}

/// Sync state for unsent chat messages queued offline.
class MessageSyncStatus {
  MessageSyncStatus._();

  static const String pending = 'pending';
  static const String failed = 'failed';
}

/// Lightweight offline chat message waiting in SQLite to be sent to Supabase.
class PendingChatMessage {
  final String id; // Client-generated UUID for duplicate prevention
  final String chatId;
  final String senderId;
  final String content;
  final String status; // 'pending' | 'failed'
  final int retryCount;
  final String? lastError;
  final DateTime createdAt;

  const PendingChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    this.status = MessageSyncStatus.pending,
    this.retryCount = 0,
    this.lastError,
    required this.createdAt,
  });

  PendingChatMessage copyWith({
    String? status,
    int? retryCount,
    String? lastError,
    bool clearError = false,
  }) {
    return PendingChatMessage(
      id: id,
      chatId: chatId,
      senderId: senderId,
      content: content,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      lastError: clearError ? null : (lastError ?? this.lastError),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'chat_id': chatId,
        'sender_id': senderId,
        'content': content,
        'status': status,
        'retry_count': retryCount,
        'last_error': lastError,
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  factory PendingChatMessage.fromMap(Map<String, dynamic> map) {
    return PendingChatMessage(
      id: map['id']?.toString() ?? '',
      chatId: map['chat_id']?.toString() ?? '',
      senderId: map['sender_id']?.toString() ?? '',
      content: map['content']?.toString() ?? '',
      status: (map['status'] ?? MessageSyncStatus.pending).toString(),
      retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
      lastError: map['last_error']?.toString(),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Summary returned by a synchronization cycle.
class SyncSummary {
  final int syncedCount;
  final int failedCount;
  final String? lastError;

  const SyncSummary({
    this.syncedCount = 0,
    this.failedCount = 0,
    this.lastError,
  });

  bool get hasErrors => failedCount > 0;
}
