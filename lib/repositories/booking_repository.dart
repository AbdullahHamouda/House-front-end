import 'package:flutter/foundation.dart';
import '../models/booking.dart';
import '../models/booking_modification.dart';
import 'booking_api_repository.dart';

class BookingRepository {
  final BookingApiRepository _apiRepository = BookingApiRepository();

  Future<List<Booking>> getMyBookings() async {
    // Legacy method - kept for backward compatibility
    return await _apiRepository.getMyBookings();
  }

  /// Get current/active bookings
  Future<List<Booking>> getMyBookingsNew() async {
    return await _apiRepository.getMyBookingsNew();
  }

  /// Get past/old bookings
  Future<List<Booking>> getMyBookingsOld() async {
    return await _apiRepository.getMyBookingsOld();
  }

  Future<List<Booking>> getOwnerRequests() async {
    return await _apiRepository.getOwnerRequests();
  }

  Future<List<BookingModification>> getModificationRequests() async {
    return await _apiRepository.getModificationRequests();
  }

  /// NEW METHOD: Get booking modifications with timeout guarantee
  Future<List<BookingModification>> getBookingModifications() async {
    return await _apiRepository.getBookingModifications();
  }

  Future<Booking> createBooking({
    required String apartmentId,
    required String apartmentTitle,
    required String apartmentImageUrl,
    required DateTime checkIn,
    required DateTime checkOut,
    required double pricePerNight,
    required String ownerId,
    required String ownerName,
  }) async {
    // Backend only needs apartmentId and dates
    return await _apiRepository.createBooking(
      apartmentId: apartmentId,
      checkIn: checkIn,
      checkOut: checkOut,
    );
  }

  Future<bool> checkConflict({
    required String apartmentId,
    required DateTime checkIn,
    required DateTime checkOut,
    String? excludeBookingId,
  }) async {
    // Backend doesn't provide conflict check - return true (no conflict)
    // Backend will validate on booking creation
    return await _apiRepository.checkConflict(
      apartmentId: apartmentId,
      checkIn: checkIn,
      checkOut: checkOut,
      excludeBookingId: excludeBookingId,
    );
  }

  Future<Booking> updateBooking({
    required String bookingId,
    required DateTime checkIn,
    required DateTime checkOut,
  }) async {
    return await _apiRepository.updateBooking(
      bookingId: bookingId,
      checkIn: checkIn,
      checkOut: checkOut,
    );
  }

  Future<void> cancelBooking(String bookingId, String reason) async {
    await _apiRepository.cancelBooking(bookingId, reason);
  }

  Future<void> approveBooking(String bookingId) async {
    await _apiRepository.approveBooking(bookingId);
  }

  Future<void> rejectBooking(String bookingId, String reason) async {
    await _apiRepository.rejectBooking(bookingId, reason);
  }

  Future<void> approveModification(int bookingChangeId) async {
    await _apiRepository.approveModification(bookingChangeId);
  }

  Future<void> rejectModification(int bookingChangeId, String reason) async {
    await _apiRepository.rejectModification(bookingChangeId, reason);
  }

  Future<List<Booking>> getBookingsForApartment(String apartmentId) async {
    return await _apiRepository.getBookingsForApartment(apartmentId);
  }

  Future<void> ownerCancelBooking(String bookingId) async {
    await _apiRepository.ownerCancelBooking(bookingId);
  }

  Future<void> markBookingCompleted(String bookingId) async {
    // Backend doesn't have this endpoint - skip
    debugPrint('markBookingCompleted endpoint not found');
  }
}

