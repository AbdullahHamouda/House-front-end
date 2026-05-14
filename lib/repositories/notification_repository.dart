import '../models/notification_model.dart';
import 'notification_api_repository.dart';

class NotificationRepository {
  final NotificationApiRepository _apiRepository = NotificationApiRepository();

  Future<List<NotificationModel>> getNotifications() async {
    return await _apiRepository.getNotifications();
  }

  Future<int> getUnreadCount() async {
    return await _apiRepository.getUnreadCount();
  }

  Future<void> markAsRead(String notificationId) async {
    await _apiRepository.markAsRead(notificationId);
  }

  Future<void> markAllAsRead() async {
    await _apiRepository.markAllAsRead();
  }

  // Notification generation methods removed - backend generates notifications
  // These are kept for backwards compatibility but do nothing
  void notifyBookingRequest(String bookingId, String apartmentTitle) {
    // Backend generates notifications automatically
  }

  void notifyBookingApproved(String bookingId, String apartmentTitle) {
    // Backend generates notifications automatically
  }

  void notifyBookingRejected(String bookingId, String apartmentTitle, String reason) {
    // Backend generates notifications automatically
  }

  void notifyBookingCancelled(String bookingId, String apartmentTitle, String reason) {
    // Backend generates notifications automatically
  }

  void notifyBookingModified(String bookingId, String apartmentTitle) {
    // Backend generates notifications automatically
  }

  void notifyNewMessage(String chatId, String senderName) {
    // Backend generates notifications automatically
  }

  void notifyPropertyDeleted(String apartmentId, String apartmentTitle) {
    // Backend generates notifications automatically
  }
}

