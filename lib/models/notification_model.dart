class NotificationModel {
  final String id;
  final String type; // booking_request, booking_approved, booking_rejected, booking_cancelled, booking_modified, message
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final String? relatedId; // booking_id, chat_id, etc.

  NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.relatedId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'title': title,
        'message': message,
        'created_at': createdAt.toIso8601String(),
        'is_read': isRead,
        'related_id': relatedId,
      };

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      NotificationModel(
        id: json['id'] as String,
        type: json['type'] as String,
        title: json['title'] as String,
        message: json['message'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        isRead: json['is_read'] as bool? ?? false,
        relatedId: json['related_id'] as String?,
      );
}

