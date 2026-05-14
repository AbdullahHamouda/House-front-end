import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../models/chat.dart';
import '../models/chat_args.dart';
import '../repositories/chat_repository.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final ChatRepository _repository = ChatRepository();
  List<Chat> _chats = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  Future<void> _loadChats() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Only call GET /chat/getConversations
      if (kDebugMode) {
        debugPrint('ChatsScreen: Calling GET /chat/getConversations');
      }
      final chats = await _repository.fetchConversations();
      if (mounted) {
        setState(() {
          _chats = chats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading conversations: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.chats),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _chats.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        localizations.noChats,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _chats.length,
                  itemBuilder: (context, index) {
                    final chat = _chats[index];
                    return ListTile(
                      leading: Stack(
                        children: [
                          CircleAvatar(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            backgroundImage: ((chat.profilePicture != null && chat.profilePicture!.isNotEmpty) ||
                                    (chat.otherUserImageUrl != null && chat.otherUserImageUrl!.isNotEmpty))
                                ? NetworkImage(chat.profilePicture ?? chat.otherUserImageUrl!)
                                : null,
                            child: ((chat.profilePicture == null || chat.profilePicture!.isEmpty) &&
                                    (chat.otherUserImageUrl == null || chat.otherUserImageUrl!.isEmpty))
                                ? Icon(
                                    Icons.person,
                                    color: theme.colorScheme.onPrimaryContainer,
                                  )
                                : null,
                          ),
                          // Unread count badge on avatar
                          if (chat.unreadCount > 0)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: theme.colorScheme.surface,
                                    width: 2,
                                  ),
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  chat.unreadCount > 99 ? '99+' : chat.unreadCount.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                      title: Text(chat.otherUserName),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (chat.apartmentTitle != null)
                            Text(
                              chat.apartmentTitle!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            chat.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      trailing: Text(
                        DateFormat('HH:mm').format(chat.lastMessageTime),
                        style: theme.textTheme.bodySmall,
                      ),
                      onTap: () async {
                        // Navigate to chat using receiverId = conversation.id (otherUserId) and otherName = conversation.name
                        // Do NOT call /chat/conversation here (leave to chat screen)
                        final receiverId = int.tryParse(chat.otherUserId);
                        if (receiverId == null || receiverId <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Invalid receiver ID'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        // Navigate and wait for return
                        final result = await context.push(
                          '/chat',
                          extra: ChatArgs(
                            receiverId: receiverId,
                            otherName: chat.otherUserName,
                            apartmentId: chat.apartmentId != null ? int.tryParse(chat.apartmentId!) : null,
                            apartmentTitle: chat.apartmentTitle,
                          ),
                        );

                        // Refresh conversations list after returning from ChatScreen
                        // This updates unread_count
                        if (mounted && result == true) {
                          if (kDebugMode) {
                            debugPrint('ChatsScreen: Refreshing conversations after returning from chat');
                          }
                          _loadChats();
                        }
                      },
                    );
                  },
                ),
    );
  }
}

