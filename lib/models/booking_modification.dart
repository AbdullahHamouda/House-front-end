import 'package:flutter/foundation.dart';

class BookingModification {
  final int id; // booking_change_id
  final int bookingId; // original booking_id
  final String startDate;
  final String endDate;
  final num totalPrice;
  final int numberOfDays;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  BookingModification({
    required this.id,
    required this.bookingId,
    required this.startDate,
    required this.endDate,
    required this.totalPrice,
    required this.numberOfDays,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  factory BookingModification.fromJson(Map<String, dynamic> json) {
    // Helper functions for safe parsing
    int _parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? 0;
      if (value is num) return value.toInt();
      return 0;
    }

    num _parseNum(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value;
      if (value is String) return num.tryParse(value) ?? 0;
      return 0;
    }

    String _parseString(dynamic value) {
      if (value == null) return '';
      return value.toString();
    }

    DateTime? _parseDate(dynamic value) {
      if (value == null) return null;
      try {
        return DateTime.parse(value.toString());
      } catch (e) {
        debugPrint('Error parsing date "$value": $e');
        return null;
      }
    }

    return BookingModification(
      id: _parseInt(json['id']),
      bookingId: _parseInt(json['booking_id']),
      startDate: _parseString(json['start_date']),
      endDate: _parseString(json['end_date']),
      totalPrice: _parseNum(json['total_price']),
      numberOfDays: _parseInt(json['number_of_days']),
      status: _parseString(json['status'] ?? 'pending'),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }
}
