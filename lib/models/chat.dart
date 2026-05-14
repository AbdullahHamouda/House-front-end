class Chat {
  final String id;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserImageUrl;
  final String? profilePicture; // Profile picture from backend "profile_picture" key
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final String? apartmentId; // If chat is about a specific apartment
  final String? apartmentTitle; // Title of apartment if chat is about specific apartment

  Chat({
    required this.id,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserImageUrl,
    this.profilePicture,
    required this.lastMessage,
    required this.lastMessageTime,
    this.unreadCount = 0,
    this.apartmentId,
    this.apartmentTitle,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'other_user_id': otherUserId,
        'other_user_name': otherUserName,
        'other_user_image_url': otherUserImageUrl,
        'profile_picture': profilePicture,
        'last_message': lastMessage,
        'last_message_time': lastMessageTime.toIso8601String(),
        'unread_count': unreadCount,
        'apartment_id': apartmentId,
        'apartment_title': apartmentTitle,
      };

  factory Chat.fromJson(Map<String, dynamic> json) => Chat(
        id: json['id'] as String,
        otherUserId: json['other_user_id'] as String,
        otherUserName: json['other_user_name'] as String,
        otherUserImageUrl: json['other_user_image_url'] as String?,
        profilePicture: json['profile_picture'] as String?,
        lastMessage: json['last_message'] as String,
        lastMessageTime: DateTime.parse(json['last_message_time'] as String),
        unreadCount: json['unread_count'] as int? ?? 0,
        apartmentId: json['apartment_id'] as String?,
        apartmentTitle: json['apartment_title'] as String?,
      );
}

class ChatMessage {
  final String id;
  final String chatId;
  final String senderId; // String for backward compatibility
  final int senderIdInt; // Int for accurate comparison
  final int receiverIdInt; // Int for accurate comparison
  final String message;
  final DateTime sentAt;
  final bool isRead;

  ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderIdInt,
    required this.receiverIdInt,
    required this.message,
    required this.sentAt,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'chat_id': chatId,
        'sender_id': senderId,
        'message': message,
        'sent_at': sentAt.toIso8601String(),
        'is_read': isRead,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final senderIdStr = json['sender_id']?.toString() ?? '0';
    final receiverIdStr = json['receiver_id']?.toString() ?? '0';
    final senderIdInt = int.tryParse(senderIdStr) ?? 0;
    final receiverIdInt = int.tryParse(receiverIdStr) ?? 0;
    
    return ChatMessage(
      id: json['id'] as String,
      chatId: json['chat_id'] as String,
      senderId: senderIdStr,
      senderIdInt: senderIdInt,
      receiverIdInt: receiverIdInt,
      message: json['message'] as String,
      sentAt: DateTime.parse(json['sent_at'] as String),
      isRead: json['is_read'] as bool? ?? false,
    );
  }
}
