import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/notification_model.dart';

class NotificationApiRepository {
  final ApiClient _apiClient = ApiClient();

  Future<List<NotificationModel>> getNotifications() async {
    try {
      final response = await _apiClient.dio.get('/user/getUnReadNotification');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> notificationsList = [];
        
        if (data is List) {
          notificationsList = data;
        } else if (data is Map && data['data'] != null) {
          notificationsList = data['data'] is List ? data['data'] : [];
        } else if (data is Map && data['notifications'] != null) {
          notificationsList = data['notifications'] is List ? data['notifications'] : [];
        }

        return notificationsList.map((json) => _parseNotification(json)).toList();
      } else {
        throw Exception('Failed to load notifications');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /user/getUnReadNotification not found - returning empty list');
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      return [];
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final response = await _apiClient.dio.get('/user/getUnReadNotification');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> notificationsList = [];
        
        if (data is List) {
          notificationsList = data;
        } else if (data is Map && data['data'] != null) {
          notificationsList = data['data'] is List ? data['data'] : [];
        } else if (data is Map && data['notifications'] != null) {
          notificationsList = data['notifications'] is List ? data['notifications'] : [];
        }

        return notificationsList.where((n) {
          final json = n as Map<String, dynamic>;
          return !(json['isRead'] ?? json['is_read'] ?? json['read'] ?? false);
        }).length;
      } else {
        return 0;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /user/getUnReadNotification not found - returning 0');
        return 0;
      }
      return 0;
    } catch (e) {
      debugPrint('Error getting unread count: $e');
      return 0;
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _apiClient.dio.post(
        '/user/maskReadNotification',
        data: {
          'notification_id': notificationId,
        },
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /user/maskReadNotification not found');
        // Don't throw - just log
      } else {
        final message = e.response?.data['message'] as String? ?? 'Failed to mark as read';
        throw Exception(message);
      }
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _apiClient.dio.get('/user/maskAllReadNotification');
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /user/maskAllReadNotification not found');
        // Don't throw - just log
      } else {
        final message = e.response?.data['message'] as String? ?? 'Failed to mark all as read';
        throw Exception(message);
      }
    }
  }

  NotificationModel _parseNotification(dynamic json) {
    if (json is! Map) {
      throw Exception('Invalid notification data format');
    }

    final data = Map<String, dynamic>.from(json);
    
    final id = (data['id'] ?? data['notification_id'] ?? '').toString();
    
    // Backend format: { "id": "...", "data": { "message": "...", "userName": "..." }, "read_at": null, "created_at": "..." }
    final notificationData = data['data'] as Map<String, dynamic>?;
    final message = notificationData?['message']?.toString() ?? 
                   data['message']?.toString() ?? 
                   data['body']?.toString() ?? 
                   data['content']?.toString() ?? '';
    final userName = notificationData?['userName']?.toString() ?? 
                    notificationData?['user_name']?.toString() ?? '';
    
    // Build title from message and userName
    final title = userName.isNotEmpty ? '$userName: $message' : message;
    final type = data['type'] ?? data['notification_type'] ?? 'general';
    
    // read_at: null means unread, non-null means read
    final readAt = data['read_at'] ?? data['readAt'];
    final isRead = readAt != null;
    
    final relatedId = (data['relatedId'] ?? data['related_id'] ?? data['booking_id'] ?? data['apartment_id'] ?? '').toString();
    
    DateTime createdAt;
    try {
      if (data['created_at'] != null) {
        createdAt = DateTime.parse(data['created_at'].toString());
      } else if (data['createdAt'] != null) {
        createdAt = DateTime.parse(data['createdAt'].toString());
      } else {
        createdAt = DateTime.now();
      }
    } catch (e) {
      createdAt = DateTime.now();
    }

    return NotificationModel(
      id: id,
      type: type.toString(),
      title: title,
      message: message,
      createdAt: createdAt,
      isRead: isRead,
      relatedId: relatedId.isEmpty ? null : relatedId,
    );
  }
}

