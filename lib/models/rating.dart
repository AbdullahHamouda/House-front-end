class Rating {
  final String id;
  final String apartmentId;
  final String bookingId;
  final String userId;
  final int rating; // 1-5
  final String? comment;
  final DateTime createdAt;

  Rating({
    required this.id,
    required this.apartmentId,
    required this.bookingId,
    required this.userId,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'apartment_id': apartmentId,
        'booking_id': bookingId,
        'user_id': userId,
        'rating': rating,
        'comment': comment,
        'created_at': createdAt.toIso8601String(),
      };

  factory Rating.fromJson(Map<String, dynamic> json) => Rating(
        id: json['id'] as String,
        apartmentId: json['apartment_id'] as String,
        bookingId: json['booking_id'] as String,
        userId: json['user_id'] as String,
        rating: json['rating'] as int,
        comment: json['comment'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
