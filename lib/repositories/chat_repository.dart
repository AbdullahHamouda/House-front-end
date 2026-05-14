import 'package:flutter/foundation.dart';
import '../models/chat.dart';
import '../models/conversation_response.dart';
import 'chat_api_repository.dart';

class ChatRepository {
  final ChatApiRepository _apiRepository = ChatApiRepository();

  /// Fetch conversations list (GET /chat/getConversations)
  Future<List<Chat>> fetchConversations() async {
    if (kDebugMode) {
      debugPrint('ChatRepository: Calling GET /chat/getConversations');
    }
    return await _apiRepository.getChats();
  }

  /// Fetch conversation messages (POST /chat/conversation {receiver_id})
  /// This also marks unread messages as read on backend
  /// Returns ConversationResponse with messages, senderName, and chatUserPic
  Future<ConversationResponse> fetchConversation(int receiverId) async {
    if (kDebugMode) {
      debugPrint('ChatRepository: Calling POST /chat/conversation with receiver_id=$receiverId');
    }
    return await _apiRepository.getConversationByReceiverId(receiverId.toString());
  }

  /// Send message (POST /chat/send {receiver_id, body})
  Future<ChatMessage> sendMessage(int receiverId, String body) async {
    if (kDebugMode) {
      debugPrint('ChatRepository: Calling POST /chat/send with receiver_id=$receiverId, body="$body"');
    }
    return await _apiRepository.sendMessage(
      receiverId: receiverId.toString(),
      message: body,
    );
  }

  // Legacy methods for backward compatibility
  Future<List<Chat>> getChats() async {
    return await fetchConversations();
  }

  Future<List<ChatMessage>> getMessagesByOtherUserId(String otherUserId) async {
    final receiverId = int.tryParse(otherUserId) ?? 0;
    if (receiverId == 0) {
      throw Exception('Invalid receiver ID: $otherUserId');
    }
    final response = await fetchConversation(receiverId);
    return response.messages;
  }

  Future<ChatMessage> sendMessageLegacy({
    required String otherUserId,
    required String message,
    required String senderId,
  }) async {
    final receiverId = int.tryParse(otherUserId) ?? 0;
    if (receiverId == 0) {
      throw Exception('Invalid receiver ID: $otherUserId');
    }
    return await sendMessage(receiverId, message);
  }

  Future<Chat> getOrCreateChat({
    required String otherUserId,
    required String otherUserName,
    String? apartmentId,
    String? apartmentTitle,
  }) async {
    return await _apiRepository.getOrCreateChat(
      otherUserId: otherUserId,
      otherUserName: otherUserName,
      apartmentId: apartmentId,
      apartmentTitle: apartmentTitle,
    );
  }

  Future<void> markAsRead(String chatId) async {
    await _apiRepository.markAsRead(chatId);
  }
}

