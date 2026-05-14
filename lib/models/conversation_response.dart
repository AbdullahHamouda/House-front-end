import 'chat.dart';

class ConversationResponse {
  final List<ChatMessage> messages;
  final String? senderName;
  final String? chatUserPic;

  ConversationResponse({
    required this.messages,
    this.senderName,
    this.chatUserPic,
  });
}






