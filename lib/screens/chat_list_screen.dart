import 'package:flutter/material.dart';
import '../widgets/margalla_skyline.dart';
import '../widgets/load_error.dart';
import '../widgets/public_profile_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/user_avatar.dart';
import '../data/app_state.dart';
import '../theme/app_theme.dart';

class ChatListScreen extends StatelessWidget {
  final BaantLoState appState;

  const ChatListScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final chats = appState.chats;

    return Column(
      children: [
        const MargallaHeading(
          title:'Messages',
          subtitle:'Your rental conversations',
          trailing: Icon(Icons.forum_outlined, size:28,color:AppColors.accent),
        ),
        // Chat Conversations
        Expanded(
          child: appState.chatsError != null
              ? Center(child: LoadError(subject: 'conversations', retry: appState.loadChats))
              : appState.isLoadingChats
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : chats.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No conversations yet. Tap "Chat in App" on any listing to start messaging!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.primaryOpacity(0.65),
                          ),
                        ),
                      ),
                    )
                  : ResponsiveContent(
                      maxWidth: ResponsiveBreakpoints.maxChatWidth,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                        itemCount: chats.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
              final chat = chats[index];
              final lastMsg = chat.lastMessage;

              return Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () => appState.openChatThread(chat.id),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        UserAvatar(
                          avatarUrl: chat.contactAvatarUrl,
                          initials: chat.contactInitials,
                          size: 46,
                          borderRadius: 15,
                          onTap: () {
                            final otherId = chat.contactId.isNotEmpty
                                ? chat.contactId
                                : (appState.currentUserId == chat.renterId
                                    ? chat.ownerId
                                    : chat.renterId);
                            if (otherId.isEmpty) return;
                            showPublicProfileSheet(
                              context,
                              appState: appState,
                              userId: otherId,
                              fallbackName: chat.contactName,
                              fallbackAvatarUrl: chat.contactAvatarUrl,
                              fallbackSector: chat.contactSector,
                              fallbackRating: chat.contactRating,
                              fallbackPhone: chat.whatsapp,
                              contextItemTitle: chat.itemTitle,
                              onOpenItem: (item) => appState.openItemDetail(
                                item.id,
                                fromScreen: AppScreen.chat,
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      chat.contactName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    chat.time,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.primaryOpacity(0.50),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                chat.itemTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.secondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                lastMsg,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.primaryOpacity(0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (chat.unread > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 20,
                            height: 20,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${chat.unread}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          ),
        ),
      ],
    );
  }
}
