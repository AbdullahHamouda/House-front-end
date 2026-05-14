import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../core/config/app_config.dart';
import '../models/chat.dart';
import '../models/conversation_response.dart';

class ChatApiRepository {
  final ApiClient _apiClient = ApiClient();

  Future<List<Chat>> getChats() async {
    try {
      final response = await _apiClient.dio.get('/chat/getConversations');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> conversationsList = [];

        // Backend format: { "conversations_count": 2, "conversations": [...] }
        if (data is Map && data['conversations'] != null) {
          conversationsList = data['conversations'] is List
              ? data['conversations']
              : [];
        } else if (data is List) {
          conversationsList = data;
        } else if (data is Map && data['data'] != null) {
          conversationsList = data['data'] is List ? data['data'] : [];
        }

        return conversationsList.map((json) => _parseChat(json)).toList();
      } else {
        throw Exception('Failed to load conversations');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint(
          'Endpoint /chat/getConversations not found - returning empty list',
        );
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading conversations: $e');
      return [];
    }
  }

  Future<List<ChatMessage>> getMessages(String chatId) async {
    // Backend doesn't have a direct getMessages endpoint
    // We need to use conversation endpoint with receiver_id
    // For now, return empty - will need to be handled differently
    debugPrint(
      'getMessages by chatId not directly supported - need receiver_id',
    );
    return [];
  }

  Future<List<ChatMessage>> getMessagesByReceiverId(String receiverId) async {
    final response = await getConversationByReceiverId(receiverId);
    return response.messages;
  }

  /// Get conversation with messages, senderName, and chatUserPic
  /// POST /chat/conversation {receiver_id} returns:
  /// {
  ///   "messages": [...],
  ///   "senderName": "First Last",
  ///   "chatUserPic": "http://.../img.jpg"
  /// }
  Future<ConversationResponse> getConversationByReceiverId(
    String receiverId,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '/chat/conversation',
        data: {'receiver_id': receiverId},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> messagesList = [];
        String? senderName;
        String? chatUserPic;

        if (data is Map) {
          // Extract messages
          if (data['messages'] != null && data['messages'] is List) {
            messagesList = data['messages'] as List;
          } else if (data['data'] != null && data['data'] is List) {
            messagesList = data['data'] as List;
          }

          // Extract senderName and chatUserPic
          senderName = data['senderName']?.toString();
          chatUserPic = data['chatUserPic']?.toString();

          if (kDebugMode) {
            debugPrint(
              'ChatApiRepository: Conversation response - messages=${messagesList.length}, senderName=$senderName, chatUserPic=$chatUserPic',
            );
          }
        } else if (data is List) {
          // Fallback: if response is directly a list
          messagesList = data;
        }

        return ConversationResponse(
          messages: messagesList
              .map((json) => _parseMessage(json, receiverId))
              .toList(),
          senderName: senderName,
          chatUserPic: chatUserPic,
        );
      } else {
        throw Exception('Failed to load conversation');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint(
          'Endpoint /chat/conversation not found - returning empty conversation',
        );
        return ConversationResponse(messages: []);
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading conversation: $e');
      return ConversationResponse(messages: []);
    }
  }

  Future<ChatMessage> sendMessage({
    required String receiverId,
    required String message,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/chat/send',
        data: {'receiver_id': receiverId, 'body': message},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        Map<String, dynamic> messageJson = {};

        if (data is Map) {
          messageJson = Map<String, dynamic>.from(data);
        } else if (data is Map && data['data'] != null && data['data'] is Map) {
          messageJson = Map<String, dynamic>.from(data['data'] as Map);
        } else if (data is Map &&
            data['message'] != null &&
            data['message'] is Map) {
          messageJson = Map<String, dynamic>.from(data['message'] as Map);
        }

        if (messageJson.isEmpty) {
          // Create a basic message from request data (fallback)
          final receiverIdInt = int.tryParse(receiverId) ?? 0;
          return ChatMessage(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            chatId: 'chat_$receiverId',
            senderId: '0',
            senderIdInt: 0, // Will be updated by caller if available
            receiverIdInt: receiverIdInt,
            message: message,
            sentAt: DateTime.now(),
            isRead: true,
          );
        }
        return _parseMessage(messageJson, receiverId);
      } else {
        throw Exception('Failed to send message');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /chat/send not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ?? 'Failed to send message';
      throw Exception(message);
    }
  }

  Future<Chat> getOrCreateChat({
    required String otherUserId,
    required String otherUserName,
    String? apartmentId,
    String? apartmentTitle,
  }) async {
    // Get conversations and find existing one
    try {
      final conversations = await getChats();
      final existing = conversations.firstWhere(
        (c) => c.otherUserId == otherUserId,
        orElse: () => Chat(
          id: '',
          otherUserId: otherUserId,
          otherUserName: otherUserName,
          lastMessage: '',
          lastMessageTime: DateTime.now(),
          apartmentId: apartmentId,
          apartmentTitle: apartmentTitle,
        ),
      );
      return existing;
    } catch (e) {
      // If no existing chat, create a new one (backend will create on first message)
      return Chat(
        id: 'new_$otherUserId',
        otherUserId: otherUserId,
        otherUserName: otherUserName,
        lastMessage: '',
        lastMessageTime: DateTime.now(),
        apartmentId: apartmentId,
        apartmentTitle: apartmentTitle,
      );
    }
  }

  Future<void> markAsRead(String chatId) async {
    // Backend doesn't have markAsRead for chat - skip
    debugPrint('markAsRead for chat not supported by backend');
  }

  Chat _parseChat(dynamic json) {
    if (json is! Map) {
      throw Exception('Invalid chat data format');
    }

    final data = Map<String, dynamic>.from(json);

    // Backend format from GET /chat/getConversations:
    // {
    //   "id": otherUser.id (this IS the receiver_id/otherUserId),
    //   "name": otherUser.firstName + ' ' + otherUser.lastName,
    //   "last_message": lastMessage?.body,
    //   "last_message_time": lastMessage?.created_at,
    //   "is_read": lastMessage?.is_read ?? false,
    //   "unread_count": count of unread messages from otherUser to current user
    // }

    // The backend's "id" field IS the otherUserId (receiver_id)
    final otherUserId =
        (data['id'] ??
                data['otherUserId'] ??
                data['other_user_id'] ??
                data['receiver_id'] ??
                data['user_id'] ??
                '')
            .toString();

    // The backend's "name" field IS the otherUserName
    final otherUserName =
        data['name']?.toString() ??
        (data['otherUserName'] ??
            data['other_user_name'] ??
            data['user_name'] ??
            'User');

    // Generate a conversation ID (since backend doesn't provide one, use otherUserId as identifier)
    final conversationId = 'chat_$otherUserId';

    // Parse profile_picture from backend (preferred) or fallback to other keys
    String? profilePicture = data['profile_picture']?.toString();
    if (profilePicture != null && profilePicture.isNotEmpty) {
      // Resolve URL: if it starts with "http" use it directly, else prepend baseUrl/storage/
      if (!profilePicture.startsWith('http')) {
        // It's a relative path, build full URL using AppConfig
        profilePicture = '${AppConfig.storageBaseUrl}$profilePicture';
      }
    }
    
    // Fallback to other image URL fields if profile_picture is not available
    final otherUserImageUrl =
        profilePicture ??
        data['otherUserImageUrl']?.toString() ??
        data['other_user_image_url']?.toString() ??
        data['user_image']?.toString() ??
        '';
    
    final lastMessage =
        data['lastMessage'] ?? data['last_message'] ?? data['message'] ?? '';
    final apartmentId = (data['apartmentId'] ?? data['apartment_id'] ?? '')
        .toString();
    final apartmentTitle =
        data['apartmentTitle'] ??
        data['apartment_title'] ??
        data['apartment']?['title'];

    DateTime lastMessageTime;
    try {
      if (data['last_message_time'] != null) {
        lastMessageTime = DateTime.parse(data['last_message_time'].toString());
      } else if (data['lastMessageTime'] != null) {
        lastMessageTime = DateTime.parse(data['lastMessageTime'].toString());
      } else if (data['updated_at'] != null) {
        lastMessageTime = DateTime.parse(data['updated_at'].toString());
      } else {
        lastMessageTime = DateTime.now();
      }
    } catch (e) {
      lastMessageTime = DateTime.now();
    }

    // Backend returns unread_count
    final unreadCount = _parseInt(
      data['unread_count'] ?? data['unreadCount'] ?? 0,
    );

    if (kDebugMode) {
      debugPrint(
        'ChatApiRepository: Parsed conversation - otherUserId=$otherUserId, name=$otherUserName, unreadCount=$unreadCount',
      );
    }

    return Chat(
      id: conversationId,
      otherUserId: otherUserId,
      otherUserName: otherUserName,
      otherUserImageUrl: otherUserImageUrl.isEmpty ? null : otherUserImageUrl,
      profilePicture: profilePicture?.isEmpty ?? true ? null : profilePicture,
      lastMessage: lastMessage,
      lastMessageTime: lastMessageTime,
      unreadCount: unreadCount,
      apartmentId: apartmentId.isEmpty ? null : apartmentId,
      apartmentTitle: apartmentTitle?.toString(),
    );
  }

  ChatMessage _parseMessage(dynamic json, String receiverId) {
    if (json is! Map) {
      throw Exception('Invalid message data format');
    }

    final data = Map<String, dynamic>.from(json);

    // Backend format: { "id": 1, "sender_id": 7, "receiver_id": 12, "body": "...", "is_read": false, "created_at": "..."}
    // Parse sender_id and receiver_id as int safely (even if server returns String)
    final senderIdInt = _parseInt(data['sender_id'] ?? data['senderId'] ?? 0);
    final receiverIdInt = _parseInt(
      data['receiver_id'] ?? data['receiverId'] ?? receiverId,
    );

    final id =
        (data['id'] ??
                data['message_id'] ??
                DateTime.now().millisecondsSinceEpoch.toString())
            .toString();
    final chatId =
        (data['chatId'] ?? data['chat_id'] ?? data['conversation_id'] ?? '')
            .toString();
    final message = data['body'] ?? data['message'] ?? data['content'] ?? '';
    final isRead = data['is_read'] ?? data['isRead'] ?? false;

    // Parse createdAt robustly
    DateTime sentAt;
    try {
      if (data['created_at'] != null) {
        sentAt = DateTime.parse(data['created_at'].toString());
      } else if (data['createdAt'] != null) {
        sentAt = DateTime.parse(data['createdAt'].toString());
      } else if (data['sent_at'] != null) {
        sentAt = DateTime.parse(data['sent_at'].toString());
      } else if (data['sentAt'] != null) {
        sentAt = DateTime.parse(data['sentAt'].toString());
      } else {
        sentAt = DateTime.now();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ChatApiRepository: Failed to parse message timestamp: $e');
      }
      sentAt = DateTime.now();
    }

    return ChatMessage(
      id: id,
      chatId: chatId.isEmpty ? 'chat_$receiverId' : chatId,
      senderId: senderIdInt.toString(), // Store as string for compatibility
      senderIdInt: senderIdInt, // Store as int for comparison
      receiverIdInt: receiverIdInt,
      message: message.toString(),
      sentAt: sentAt,
      isRead: isRead is bool
          ? isRead
          : (isRead.toString().toLowerCase() == 'true'),
    );
  }

  int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }
}
