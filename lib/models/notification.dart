enum NotificationType {
  bookingRequest,
  bookingApproved,
  bookingRejected,
  bookingCancelled,
  bookingModified,
  modificationRequest,
  modificationApproved,
  modificationRejected,
}

class AppNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final String? relatedBookingId;
  final String? relatedApartmentId;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.relatedBookingId,
    this.relatedApartmentId,
  });
}

