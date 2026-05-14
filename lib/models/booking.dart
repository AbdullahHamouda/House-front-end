class Booking {
  final String id;
  final String apartmentId;
  final String apartmentTitle;
  final String apartmentImageUrl;
  final DateTime checkIn;
  final DateTime checkOut;
  final double totalPrice;
  final String status; // Backend enum: 'active', 'cancelled', 'completed'
  final String? paymentStatus;
  final String? bookingStatus;
  final String? rejectReason;
  final String? cancelReason;
  final String ownerId;
  final String ownerName;
  final DateTime createdAt;
  final DateTime? modifiedAt;

  Booking({
    required this.id,
    required this.apartmentId,
    required this.apartmentTitle,
    required this.apartmentImageUrl,
    required this.checkIn,
    required this.checkOut,
    required this.totalPrice,
    required this.status,
    this.paymentStatus,
    this.bookingStatus,
    this.rejectReason,
    this.cancelReason,
    required this.ownerId,
    required this.ownerName,
    required this.createdAt,
    this.modifiedAt,
  });

  bool get isPast => checkOut.isBefore(DateTime.now());
  bool get isActive => status == 'active' && !isPast;
  // Rating allowed ONLY when status == 'completed' (backend requirement)
  bool get canRate => status.toLowerCase() == 'completed';

  Map<String, dynamic> toJson() => {
        'id': id,
        'apartment_id': apartmentId,
        'apartment_title': apartmentTitle,
        'apartment_image_url': apartmentImageUrl,
        'check_in': checkIn.toIso8601String(),
        'check_out': checkOut.toIso8601String(),
        'total_price': totalPrice,
        'status': status,
        'reject_reason': rejectReason,
        'cancel_reason': cancelReason,
        'owner_id': ownerId,
        'owner_name': ownerName,
        'created_at': createdAt.toIso8601String(),
        'modified_at': modifiedAt?.toIso8601String(),
      };

  factory Booking.fromJson(Map<String, dynamic> json) {
    int _parseInt(dynamic value) {
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? 0;
      if (value is num) return value.toInt();
      return 0;
    }

    double _parseDouble(dynamic value) {
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      if (value is num) return value.toDouble();
      return 0.0;
    }

    return Booking(
      id: (json['id'] ?? json['booking_id'] ?? '').toString(),
      apartmentId: (json['apartment_id'] ?? json['apartmentId'] ?? '').toString(),
      apartmentTitle: (json['apartment_title'] ?? json['apartmentTitle'] ?? '').toString(),
      apartmentImageUrl: (json['apartment_image_url'] ?? json['apartmentImageUrl'] ?? '').toString(),
      checkIn: DateTime.parse((json['check_in'] ?? json['checkIn'] ?? json['start_date'] ?? '').toString()),
      checkOut: DateTime.parse((json['check_out'] ?? json['checkOut'] ?? json['end_date'] ?? '').toString()),
      totalPrice: _parseDouble(json['total_price'] ?? json['totalPrice'] ?? 0),
      status: (json['status'] ?? json['booking_status'] ?? 'active').toString(),
      paymentStatus: json['payment_status']?.toString(),
      bookingStatus: json['booking_status']?.toString(),
      rejectReason: json['reject_reason']?.toString(),
      cancelReason: json['cancel_reason']?.toString(),
      ownerId: (json['owner_id'] ?? json['ownerId'] ?? json['user_id'] ?? '').toString(),
      ownerName: (json['owner_name'] ?? json['ownerName'] ?? json['user_name'] ?? 'Owner').toString(),
      createdAt: DateTime.parse((json['created_at'] ?? json['createdAt'] ?? DateTime.now().toIso8601String()).toString()),
      modifiedAt: json['modified_at'] != null || json['modifiedAt'] != null || json['updated_at'] != null
          ? DateTime.parse((json['modified_at'] ?? json['modifiedAt'] ?? json['updated_at'] ?? '').toString())
          : null,
    );
  }
}
