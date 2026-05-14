import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/chat.dart';
import '../repositories/chat_repository.dart';
import '../features/auth/data/auth_repository.dart';

class ChatScreen extends StatefulWidget {
  final String? chatId; // if provided, use this chat
  final String? otherUserId; // if chatId not provided
  final String? apartmentId; // Optional: apartment this chat is about
  final String? apartmentTitle; // خptional: apartment title

  const ChatScreen({
    super.key,
    this.chatId,
    this.otherUserId,
    this.apartmentId,
    this.apartmentTitle,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatRepository _repository = ChatRepository();
  final AuthRepository _authRepository = AuthRepository();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  int? _currentUserIdInt; // Store as int for accurate comparison
  String? _currentUserId; // Keep for backward compatibility
  String? _headerName; // From backend senderName
  String? _headerPic; // From backend chatUserPic
  bool _isLoading = true;
  bool _isSending = false;
  bool _isFetching = false; // Prevent overlapping polling calls
  Timer? _pollingTimer; // Polling timer

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  Future<void> _initializeChat() async {
    // Get current user ID from auth
    try {
      final user = await _authRepository.getProfile();
      if (mounted) {
        setState(() {
          _currentUserIdInt = user.id;
          _currentUserId = user.id.toString();
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ChatScreen: Failed to get current user ID: $e');
      }
      // Fallback: use 0 (will show error)
      if (mounted) {
        setState(() {
          _currentUserIdInt = 0;
          _currentUserId = '';
        });
      }
    }

    // Load conversation exactly once
    if (widget.otherUserId != null && widget.otherUserId!.isNotEmpty) {
      final receiverId = int.tryParse(widget.otherUserId!);
      if (receiverId != null && receiverId > 0) {
        await _fetchConversation(receiverId, isInitialLoad: true);
        
        // Start polling every 3 seconds
        _startPolling(receiverId);
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Fetch conversation and update UI
  Future<void> _fetchConversation(int receiverId, {bool isInitialLoad = false}) async {
    if (_isFetching) {
      if (kDebugMode) {
        debugPrint('ChatScreen: Already fetching, skipping duplicate call');
      }
      return;
    }

    _isFetching = true;
    try {
      final response = await _repository.fetchConversation(receiverId);
      
      if (mounted) {
        final previousMessageCount = _messages.length;
        final newMessageCount = response.messages.length;
        
        setState(() {
          // Update header info from backend (prefer backend values)
          if (response.senderName != null && response.senderName!.isNotEmpty) {
            _headerName = response.senderName;
          }
          if (response.chatUserPic != null && response.chatUserPic!.isNotEmpty) {
            _headerPic = response.chatUserPic;
          }
          
          _messages = response.messages;
          if (isInitialLoad) {
            _isLoading = false;
          }
        });

        // If new messages arrived and user is near bottom, scroll to bottom
        if (newMessageCount > previousMessageCount) {
          if (kDebugMode) {
            debugPrint('ChatScreen: New messages detected ($previousMessageCount -> $newMessageCount)');
          }
          // Check if user is near bottom (within 200px)
          if (_scrollController.hasClients) {
            final maxScroll = _scrollController.position.maxScrollExtent;
            final currentScroll = _scrollController.position.pixels;
            if (maxScroll - currentScroll < 200) {
              _scrollToBottom();
            }
          } else {
            _scrollToBottom();
          }
        } else if (isInitialLoad) {
          _scrollToBottom();
        }
      }
    } catch (e) {
      if (mounted) {
        if (isInitialLoad) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error loading chat: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        } else {
          // Silent fail for polling
          if (kDebugMode) {
            debugPrint('ChatScreen: Polling error (silent): $e');
          }
        }
      }
    } finally {
      _isFetching = false;
    }
  }

  /// Start polling for new messages every 3 seconds
  void _startPolling(int receiverId) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        _fetchConversation(receiverId, isInitialLoad: false);
      } else {
        timer.cancel();
      }
    });
  }

  /// Stop polling when screen is not visible
  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  @override
  void dispose() {
    _stopPolling();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Pop with result=true to trigger conversations refresh
  void _popWithResult() {
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  // Removed _loadChat() - conversation is loaded in _initializeChat() using Future

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;
    if (_isSending) return;
    if (widget.otherUserId == null || widget.otherUserId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot send message: receiver ID not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot send message: user not authenticated'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final messageText = _messageController.text.trim();
    final receiverId = int.tryParse(widget.otherUserId!);
    if (receiverId == null || receiverId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid receiver ID'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Clear input immediately
    _messageController.clear();

    // Create optimistic message (sender_id = currentUserId, receiver_id = receiverId, body, created_at=now, is_read=true)
    // Use int values for accurate comparison
    final optimisticMessage = ChatMessage(
      id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
      chatId: 'chat_$receiverId',
      senderId: _currentUserId!,
      senderIdInt: _currentUserIdInt ?? 0,
      receiverIdInt: receiverId,
      message: messageText,
      sentAt: DateTime.now(),
      isRead: true, // Optimistic message is marked as read
    );

    // Insert optimistic message immediately and scroll to bottom
    if (mounted) {
      setState(() {
        _messages.add(optimisticMessage);
        _isSending = true;
      });
      _scrollToBottom();
    }

    try {
      // Call POST /chat/send {receiver_id, body}
      if (kDebugMode) {
        debugPrint('ChatScreen: Sending message via POST /chat/send');
      }
      final serverMessage = await _repository.sendMessage(receiverId, messageText);
      
      // Replace optimistic message with server response (optional - we keep optimistic for now)
      if (mounted) {
        setState(() {
          // Find and replace optimistic message with server message
          final optimisticIndex = _messages.indexWhere((m) => m.id == optimisticMessage.id);
          if (optimisticIndex >= 0) {
            _messages[optimisticIndex] = serverMessage;
          } else {
            // If not found, just add server message
            _messages.add(serverMessage);
          }
          _isSending = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        // Mark optimistic message as failed
        setState(() {
          final failedIndex = _messages.indexWhere((m) => m.id == optimisticMessage.id);
          if (failedIndex >= 0) {
            // Remove failed message or mark it visually
            _messages.removeAt(failedIndex);
          }
          _isSending = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending message: ${e.toString()}'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () {
                _messageController.text = messageText;
                _sendMessage();
              },
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Chat'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (widget.otherUserId == null || widget.otherUserId!.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Chat'),
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red),
              SizedBox(height: 16),
              Text('Receiver ID missing'),
            ],
          ),
        ),
      );
    }

    // Get other user name from backend (prefer senderName) or fallback
    final displayName = _headerName ?? widget.apartmentTitle ?? 'User';
    final displayPic = _headerPic;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _popWithResult,
        ),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              backgroundImage: (displayPic != null && displayPic.isNotEmpty)
                  ? NetworkImage(displayPic)
                  : null,
              child: (displayPic == null || displayPic.isEmpty)
                  ? Icon(
                      Icons.person,
                      color: theme.colorScheme.onPrimaryContainer,
                    )
                  : null,
              onBackgroundImageError: (exception, stackTrace) {
                // Image failed to load - will show default icon
              },
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(displayName),
                  if (widget.apartmentTitle != null && _headerName != null)
                    Text(
                      widget.apartmentTitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                // Use sender_id (int) vs currentUserIdInt for accurate comparison
                // Also support string comparison for backward compatibility
                final isMe = _currentUserIdInt != null
                    ? message.senderIdInt == _currentUserIdInt
                    : message.senderId == _currentUserId;
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isMe
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.message,
                          style: TextStyle(
                            color: isMe
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('HH:mm').format(message.sentAt),
                          style: TextStyle(
                            color: isMe
                                ? theme.colorScheme.onPrimary.withOpacity(0.7)
                                : theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _isSending ? null : _sendMessage,
                  icon: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

