import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/booking.dart';
import '../models/booking_modification.dart';

class BookingApiRepository {
  final ApiClient _apiClient = ApiClient();

  Future<List<Booking>> getMyBookings() async {
    // عربي (سوري): دالة قديمة - محفوظة للتوافق مع الإصدارات السابقة | EN: Legacy method - kept for backward compatibility
    // عربي (سوري): استخدم getMyBookingsNew() و getMyBookingsOld() بدلاً منها | EN: Use getMyBookingsNew() and getMyBookingsOld() instead
    return getMyBookingsNew();
  }

  /// عربي (سوري): GET /user/viewBookingsNew - الحجوزات الحالية/النشطة | EN: GET /user/viewBookingsNew - Current/active bookings
  Future<List<Booking>> getMyBookingsNew() async {
    try {
      final response = await _apiClient.dio.get('/user/viewBookingsNew');

      // عربي (سوري): سجّل الجواب الخام للتشخيص | EN: Log raw response for debugging
      debugPrint('getMyBookingsNew: Response status: ${response.statusCode}');
      debugPrint(
        'getMyBookingsNew: Response data type: ${response.data.runtimeType}',
      );
      debugPrint('getMyBookingsNew: Raw response data: ${response.data}');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> bookingsList = [];

        // عربي (سوري): دعم عدة صيغ جواب | EN: Support multiple response formats
        if (data is List) {
          bookingsList = data;
          debugPrint(
            'getMyBookingsNew: Response is List (${bookingsList.length} items)',
          );
        } else if (data is Map) {
          if (data['bookings'] != null && data['bookings'] is List) {
            bookingsList = data['bookings'] as List;
            debugPrint(
              'getMyBookingsNew: Found bookings in "bookings" key (${bookingsList.length} items)',
            );
          } else if (data['data'] != null && data['data'] is List) {
            bookingsList = data['data'] as List;
            debugPrint(
              'getMyBookingsNew: Found bookings in "data" key (${bookingsList.length} items)',
            );
          } else {
            debugPrint(
              'getMyBookingsNew: Unexpected response shape. Keys: ${data.keys.toList()}',
            );
            // عربي (سوري): حاول تلقى أي قيمة List | EN: Try to find any List value
            for (final key in data.keys) {
              if (data[key] is List) {
                bookingsList = data[key] as List;
                debugPrint(
                  'getMyBookingsNew: Found List in key "$key" (${bookingsList.length} items)',
                );
                break;
              }
            }
          }
        } else {
          debugPrint(
            'getMyBookingsNew: Unexpected response type: ${data.runtimeType}',
          );
        }

        // عربي (سوري): استخرج الحجوزات مع معالجة الأخطاء | EN: Parse bookings with error handling
        final List<Booking> parsedBookings = [];
        for (int i = 0; i < bookingsList.length; i++) {
          try {
            final booking = _parseBooking(bookingsList[i]);
            parsedBookings.add(booking);
          } catch (e, stackTrace) {
            debugPrint('Error parsing booking at index $i: $e');
            debugPrint('Stack trace: $stackTrace');
            debugPrint('Booking data: ${bookingsList[i]}');
            // عربي (سوري): أكمل استخراج الحجوزات الأخرى حتى لو واحد فشل | EN: Continue parsing other bookings even if one fails
          }
        }
        return parsedBookings;
      } else {
        throw Exception('Failed to load current bookings');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint(
          'Endpoint /user/viewBookingsNew not found - returning empty list',
        );
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading current bookings: $e');
      rethrow;
    }
  }

  /// عربي (سوري): GET /user/viewBookingsOld - الحجوزات الماضية/القديمة | EN: GET /user/viewBookingsOld - Past/old bookings
  Future<List<Booking>> getMyBookingsOld() async {
    try {
      final response = await _apiClient.dio.get('/user/viewBookingsOld');

      // عربي (سوري): سجّل الجواب الخام للتشخيص | EN: Log raw response for debugging
      debugPrint('getMyBookingsOld: Response status: ${response.statusCode}');
      debugPrint(
        'getMyBookingsOld: Response data type: ${response.data.runtimeType}',
      );
      debugPrint('getMyBookingsOld: Raw response data: ${response.data}');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> bookingsList = [];

        // عربي (سوري): دعم عدة صيغ جواب | EN: Support multiple response formats
        if (data is List) {
          bookingsList = data;
          debugPrint(
            'getMyBookingsOld: Response is List (${bookingsList.length} items)',
          );
        } else if (data is Map) {
          if (data['bookings'] != null && data['bookings'] is List) {
            bookingsList = data['bookings'] as List;
            debugPrint(
              'getMyBookingsOld: Found bookings in "bookings" key (${bookingsList.length} items)',
            );
          } else if (data['data'] != null && data['data'] is List) {
            bookingsList = data['data'] as List;
            debugPrint(
              'getMyBookingsOld: Found bookings in "data" key (${bookingsList.length} items)',
            );
          } else {
            debugPrint(
              'getMyBookingsOld: Unexpected response shape. Keys: ${data.keys.toList()}',
            );
            // عربي (سوري): حاول تلقى أي قيمة List | EN: Try to find any List value
            for (final key in data.keys) {
              if (data[key] is List) {
                bookingsList = data[key] as List;
                debugPrint(
                  'getMyBookingsOld: Found List in key "$key" (${bookingsList.length} items)',
                );
                break;
              }
            }
          }
        } else {
          debugPrint(
            'getMyBookingsOld: Unexpected response type: ${data.runtimeType}',
          );
        }

        // عربي (سوري): استخرج الحجوزات مع معالجة الأخطاء | EN: Parse bookings with error handling
        final List<Booking> parsedBookings = [];
        for (int i = 0; i < bookingsList.length; i++) {
          try {
            final booking = _parseBooking(bookingsList[i]);
            parsedBookings.add(booking);
          } catch (e, stackTrace) {
            debugPrint('Error parsing booking at index $i: $e');
            debugPrint('Stack trace: $stackTrace');
            debugPrint('Booking data: ${bookingsList[i]}');
            // عربي (سوري): أكمل استخراج الحجوزات الأخرى حتى لو واحد فشل | EN: Continue parsing other bookings even if one fails
          }
        }
        return parsedBookings;
      } else {
        throw Exception('Failed to load past bookings');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint(
          'Endpoint /user/viewBookingsOld not found - returning empty list',
        );
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading past bookings: $e');
      rethrow;
    }
  }

  Future<List<Booking>> getOwnerRequests() async {
    try {
      debugPrint('getOwnerRequests: Calling GET /api/apartment/viewCurrentReservations');
      final response = await _apiClient.dio.get(
        '/apartment/viewCurrentReservations',
      );

      debugPrint('getOwnerRequests: Response statusCode=${response.statusCode}');
      debugPrint('getOwnerRequests: Response data type=${response.data.runtimeType}');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> requestsList = [];

        if (data is List) {
          requestsList = data;
          debugPrint('getOwnerRequests: Response is List with ${requestsList.length} items');
        } else if (data is Map) {
          debugPrint('getOwnerRequests: Response is Map with keys: ${data.keys.toList()}');
          if (data['bookings'] != null && data['bookings'] is List) {
            requestsList = data['bookings'] as List;
            debugPrint('getOwnerRequests: Found list in "bookings" key: ${requestsList.length} items');
          } else if (data['reservations'] != null && data['reservations'] is List) {
            requestsList = data['reservations'] as List;
            debugPrint('getOwnerRequests: Found list in "reservations" key: ${requestsList.length} items');
          } else if (data['data'] != null && data['data'] is List) {
            requestsList = data['data'] as List;
            debugPrint('getOwnerRequests: Found list in "data" key: ${requestsList.length} items');
          } else if (data['requests'] != null && data['requests'] is List) {
            requestsList = data['requests'] as List;
            debugPrint('getOwnerRequests: Found list in "requests" key: ${requestsList.length} items');
          } else {
            debugPrint('getOwnerRequests: No list found in response Map');
          }
        }

        // عربي (سوري): استخرج الحجوزات مع معالجة الأخطاء | EN: Parse bookings with error handling
        final List<Booking> parsedBookings = [];
        for (int i = 0; i < requestsList.length; i++) {
          try {
            final booking = _parseBooking(requestsList[i]);
            parsedBookings.add(booking);
          } catch (e, stackTrace) {
            debugPrint('Error parsing booking at index $i: $e');
            debugPrint('Stack trace: $stackTrace');
            debugPrint('Booking data: ${requestsList[i]}');
            // عربي (سوري): أكمل استخراج الحجوزات الأخرى حتى لو واحد فشل | EN: Continue parsing other bookings even if one fails
          }
        }
        debugPrint('getOwnerRequests: Successfully parsed ${parsedBookings.length} out of ${requestsList.length} bookings');
        return parsedBookings;
      } else {
        throw Exception('Failed to load owner requests: status ${response.statusCode}');
      }
    } on DioException catch (e) {
      debugPrint('getOwnerRequests: DioException: statusCode=${e.response?.statusCode}, message=${e.message}');
      debugPrint('getOwnerRequests: Response data: ${e.response?.data}');
      if (e.response?.statusCode == 404) {
        debugPrint(
          'Endpoint /apartment/viewCurrentReservations not found - returning empty list',
        );
        return [];
      }
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('Error loading owner requests: $e');
      debugPrint('Stack trace: $stackTrace');
      return [];
    }
  }

  Future<List<BookingModification>> getModificationRequests() async {
    try {
      debugPrint('getModificationRequests: START - Calling GET /api/apartment/viewCurrentBookingsThatNeedModification');
      final response = await _apiClient.dio.get(
        '/apartment/viewCurrentBookingsThatNeedModification',
      );

      debugPrint('getModificationRequests: Response statusCode=${response.statusCode}');
      debugPrint('getModificationRequests: Response data type=${response.data.runtimeType}');
      debugPrint('getModificationRequests: Response data: ${response.data}');

      // Handle 404 as empty state (valid - no modifications found)
      if (response.statusCode == 404) {
        debugPrint('getModificationRequests: 404 response - interpreted as empty modifications');
        final responseData = response.data;
        if (responseData is Map && responseData.containsKey('message')) {
          debugPrint('getModificationRequests: Backend message: ${responseData['message']}');
        }
        return [];
      }

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> requestsList = [];

        if (data is List) {
          requestsList = data;
          debugPrint('getModificationRequests: PARSING BRANCH - Response is direct List with ${requestsList.length} items');
        } else if (data is Map) {
          debugPrint('getModificationRequests: Response is Map with keys: ${data.keys.toList()}');
          
          // Check if it's a single modification object (has booking_id and start_date keys)
          if (data.containsKey('booking_id') && data.containsKey('start_date')) {
            debugPrint('getModificationRequests: PARSING BRANCH - Single modification Map detected (has booking_id and start_date)');
            requestsList = [data];
            debugPrint('getModificationRequests: Wrapped single modification into list (1 item)');
          }
          // عربي (سوري): شوف لو هو بس رسالة (ما المفروض يصير مع 200، بس احذر) | EN: Check if it's just a message (shouldn't happen with 200, but be safe)
          else if (data.containsKey('message') && !data.containsKey('bookings') && !data.containsKey('data') && !data.containsKey('reservations')) {
            debugPrint('getModificationRequests: PARSING BRANCH - Map contains only message, treating as empty');
            return [];
          }
          // Check for wrapped responses with list keys
          else if (data['bookings'] != null && data['bookings'] is List) {
            requestsList = data['bookings'] as List;
            debugPrint('getModificationRequests: PARSING BRANCH - Found list in "bookings" key: ${requestsList.length} items');
          } else if (data['reservations'] != null && data['reservations'] is List) {
            requestsList = data['reservations'] as List;
            debugPrint('getModificationRequests: PARSING BRANCH - Found list in "reservations" key: ${requestsList.length} items');
          } else if (data['data'] != null && data['data'] is List) {
            requestsList = data['data'] as List;
            debugPrint('getModificationRequests: PARSING BRANCH - Found list in "data" key: ${requestsList.length} items');
          }
          // Check for numeric-key map like {"0": {...}, "1": {...}}
          else if (data.keys.every((key) => key is String && int.tryParse(key) != null)) {
            debugPrint('getModificationRequests: PARSING BRANCH - Numeric-key map detected, converting to list');
            requestsList = data.values.toList();
            debugPrint('getModificationRequests: Converted numeric-key map to list: ${requestsList.length} items');
          } else {
            debugPrint('getModificationRequests: PARSING BRANCH - No recognizable structure found in Map. Available keys: ${data.keys.toList()}');
            return [];
          }
        } else {
          debugPrint('getModificationRequests: PARSING BRANCH - Unexpected response type: ${data.runtimeType}');
          return [];
        }

        // Parse booking_changes rows into BookingModification objects
        final List<BookingModification> parsedModifications = [];
        for (int i = 0; i < requestsList.length; i++) {
          try {
            final modification = BookingModification.fromJson(requestsList[i] as Map<String, dynamic>);
            parsedModifications.add(modification);
            debugPrint('getModificationRequests: Parsed modification $i: id=${modification.id}, booking_id=${modification.bookingId}');
          } catch (e, stackTrace) {
            debugPrint('getModificationRequests: Error parsing modification at index $i: $e');
            debugPrint('Stack trace: $stackTrace');
            debugPrint('Modification data: ${requestsList[i]}');
            // Continue parsing other modifications even if one fails
          }
        }
        debugPrint('getModificationRequests: END - Successfully parsed ${parsedModifications.length} out of ${requestsList.length} modifications');
        return parsedModifications;
      } else {
        throw Exception('Failed to load modification requests: status ${response.statusCode}');
      }
    } on DioException catch (e) {
      debugPrint('getModificationRequests: DioException: statusCode=${e.response?.statusCode}, message=${e.message}');
      debugPrint('getModificationRequests: Response data: ${e.response?.data}');
      // Treat 404 as empty state (not an error)
      if (e.response?.statusCode == 404) {
        debugPrint('getModificationRequests: 404 in DioException - interpreted as empty modifications');
        return [];
      }
      // Re-throw other DioExceptions as real errors
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('getModificationRequests: Error loading modification requests: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<Booking> createBooking({
    required String apartmentId,
    required DateTime checkIn,
    required DateTime checkOut,
  }) async {
    try {
      // Convert apartmentId to int (backend expects int)
      final apartmentIdInt = int.tryParse(apartmentId);
      if (apartmentIdInt == null) {
        throw Exception('Invalid apartment ID: $apartmentId');
      }

      final response = await _apiClient.dio.post(
        '/booking/create',
        data: {
          'apartment_id': apartmentIdInt,
          'start_date': _formatDate(checkIn),
          'end_date': _formatDate(checkOut),
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;

        // عربي (سوري): سجّل الجواب الخام للتشخيص | EN: Log raw response for debugging
        debugPrint(
          'createBooking: Raw response status: ${response.statusCode}',
        );
        debugPrint(
          'createBooking: Raw response data type: ${data.runtimeType}',
        );
        debugPrint('createBooking: Raw response data: $data');

        Map<String, dynamic> bookingJson = {};

        // عربي (سوري): دعم عدة صيغ جواب | EN: Support multiple response formats
        if (data is Map) {
          // Check if it's wrapped in a key
          if (data['booking'] != null && data['booking'] is Map) {
            bookingJson = Map<String, dynamic>.from(data['booking'] as Map);
            debugPrint('createBooking: Found booking in "booking" key');
          } else if (data['data'] != null && data['data'] is Map) {
            bookingJson = Map<String, dynamic>.from(data['data'] as Map);
            debugPrint('createBooking: Found booking in "data" key');
          } else {
            // Direct booking object
            bookingJson = Map<String, dynamic>.from(data);
            debugPrint(
              'createBooking: Response is direct booking Map with keys: ${bookingJson.keys.toList()}',
            );
          }
        } else {
          debugPrint(
            'createBooking: Unexpected response type: ${data.runtimeType}',
          );
          throw Exception(
            'Invalid response format from server: expected Map, got ${data.runtimeType}',
          );
        }

        if (bookingJson.isEmpty) {
          debugPrint('createBooking: bookingJson is empty after parsing');
          throw Exception('Invalid response from server: empty booking data');
        }

        // Parse booking with robust error handling
        try {
          debugPrint(
            'createBooking: Attempting to parse booking with keys: ${bookingJson.keys.toList()}',
          );
          final booking = _parseBooking(bookingJson);
          debugPrint(
            'createBooking: Successfully parsed booking with id: ${booking.id}',
          );
          return booking;
        } catch (parseError, stackTrace) {
          debugPrint('createBooking: Error parsing booking: $parseError');
          debugPrint('createBooking: Stack trace: $stackTrace');
          debugPrint('createBooking: Raw booking data: $bookingJson');
          // Re-throw with more context
          throw Exception('Error parsing booking response: $parseError');
        }
      } else {
        debugPrint(
          'createBooking: Unexpected status code: ${response.statusCode}',
        );
        throw Exception(
          'Failed to create booking: status ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /booking/create not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ??
          e.response?.data['errors']?.toString() ??
          'Failed to create booking';
      throw Exception(message);
    } catch (e) {
      // Re-throw parsing errors with more context
      if (e.toString().contains('type') && e.toString().contains('subtype')) {
        debugPrint('createBooking: Type error detected: $e');
        debugPrint(
          'createBooking: Response data: ${e is DioException ? e.response?.data : 'N/A'}',
        );
        throw Exception('Error parsing booking response. Please try again.');
      }
      rethrow;
    }
  }

  Future<bool> checkConflict({
    required String apartmentId,
    required DateTime checkIn,
    required DateTime checkOut,
    String? excludeBookingId,
  }) async {
    // Backend doesn't provide conflict check endpoint - return true (no conflict)
    // Frontend will rely on backend validation when creating booking
    debugPrint('Conflict check not available from backend - skipping');
    return true;
  }

  Future<Booking> updateBooking({
    required String bookingId,
    required DateTime checkIn,
    required DateTime checkOut,
  }) async {
    try {
      debugPrint('updateBooking: Requesting modification for booking $bookingId');
      debugPrint('updateBooking: New dates: ${_formatDate(checkIn)} to ${_formatDate(checkOut)}');
      
      final response = await _apiClient.dio.put(
        '/booking/edit',
        data: {
          'booking_id': int.tryParse(bookingId) ?? bookingId,
          'start_date': _formatDate(checkIn),
          'end_date': _formatDate(checkOut),
        },
      );

      debugPrint('updateBooking: Response status: ${response.statusCode}');
      debugPrint('updateBooking: Raw response data: ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        
        // Backend may return { "message": "..." } or the booking object
        // If it's just a message, that's fine - caller should refresh the list
        if (data is Map) {
          if (data['message'] != null) {
            debugPrint('updateBooking: Success message: ${data['message']}');
            // Return a placeholder - caller should refresh booking list
            // The booking status will be "pending" after modification request
            throw Exception('Modification request sent successfully - please refresh');
          }
          // If booking object is returned, parse it
          Map<String, dynamic> bookingJson = {};
          if (data['booking'] != null && data['booking'] is Map) {
            bookingJson = Map<String, dynamic>.from(data['booking'] as Map);
          } else if (data['data'] != null && data['data'] is Map) {
            bookingJson = Map<String, dynamic>.from(data['data'] as Map);
          } else {
            bookingJson = Map<String, dynamic>.from(data);
          }
          if (bookingJson.isNotEmpty) {
            return _parseBooking(bookingJson);
          }
        }
        // If we get here, response format is unexpected but status is 200/201
        // Consider it success and let caller refresh
        throw Exception('Modification request sent - please refresh');
      } else {
        throw Exception('Failed to update booking: status ${response.statusCode}');
      }
    } on DioException catch (e) {
      debugPrint('updateBooking: DioException: ${e.message}');
      debugPrint('updateBooking: Response: ${e.response?.data}');
      
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /booking/edit not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ??
          e.response?.data['errors']?.toString() ??
          'Failed to update booking';
      throw Exception(message);
    } catch (e) {
      // Re-throw if it's our success message, otherwise wrap
      if (e.toString().contains('Modification request sent')) {
        rethrow;
      }
      debugPrint('updateBooking: Error: $e');
      throw Exception('Failed to update booking: $e');
    }
  }

  Future<void> cancelBooking(String bookingId, String reason) async {
    try {
      // User cancel: POST with { "booking_id": 12, "cancel_reason": "..." }
      await _apiClient.dio.put(
        '/booking/cancel',
        data: {'booking_id': bookingId, 'cancel_reason': reason},
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /booking/cancel not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ?? 'Failed to cancel booking';
      throw Exception(message);
    }
  }

  Future<void> approveBooking(String bookingId) async {
    try {
      debugPrint('approveBooking: Approving booking $bookingId');
      final bookingIdInt = int.tryParse(bookingId) ?? bookingId;
      final response = await _apiClient.dio.put(
        '/apartment/acceptOrRejectAReservation',
        data: {
          'booking_id': bookingIdInt,
          'action': 'accept',
          'reject_reason': null,
        },
      );
      debugPrint('approveBooking: Response status: ${response.statusCode}');
      debugPrint('approveBooking: Response data: ${response.data}');
    } on DioException catch (e) {
      debugPrint('approveBooking: DioException: ${e.message}');
      debugPrint('approveBooking: Response: ${e.response?.data}');
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/acceptOrRejectAReservation not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ?? 'Failed to approve booking';
      throw Exception(message);
    }
  }

  Future<void> rejectBooking(String bookingId, String reason) async {
    try {
      debugPrint('rejectBooking: Rejecting booking $bookingId with reason: $reason');
      final bookingIdInt = int.tryParse(bookingId) ?? bookingId;
      final response = await _apiClient.dio.put(
        '/apartment/acceptOrRejectAReservation',
        data: {
          'booking_id': bookingIdInt,
          'action': 'reject',
          'reject_reason': reason.isNotEmpty ? reason : null,
        },
      );
      debugPrint('rejectBooking: Response status: ${response.statusCode}');
      debugPrint('rejectBooking: Response data: ${response.data}');
    } on DioException catch (e) {
      debugPrint('rejectBooking: DioException: ${e.message}');
      debugPrint('rejectBooking: Response: ${e.response?.data}');
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/acceptOrRejectAReservation not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ?? 'Failed to reject booking';
      throw Exception(message);
    }
  }

  Future<void> approveModification(int bookingChangeId) async {
    try {
      debugPrint('approveModification: START - Approving modification with id=$bookingChangeId');
      debugPrint('approveModification: Backend expects booking_id to be the booking_changes.id (modification.id)');
      
      final requestBody = {
        'booking_id': bookingChangeId,
        'action': 'accept',
        'reject_reason': null,
      };
      debugPrint('approveModification: Request body: $requestBody');
      debugPrint('approveModification: Sending booking_id=$bookingChangeId (this is the booking_changes.id)');
      
      final response = await _apiClient.dio.put(
        '/apartment/acceptOrRejectAReservationModifyIt',
        data: requestBody,
      );
      debugPrint('approveModification: END - Response status: ${response.statusCode}');
      debugPrint('approveModification: Response data: ${response.data}');
    } on DioException catch (e) {
      debugPrint('approveModification: DioException: ${e.message}');
      debugPrint('approveModification: Response: ${e.response?.data}');
      if (e.response?.statusCode == 404) {
        debugPrint(
          'Endpoint /apartment/acceptOrRejectAReservationModifyIt not found',
        );
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ??
          'Failed to approve modification';
      throw Exception(message);
    }
  }

  Future<void> rejectModification(int bookingChangeId, String reason) async {
    try {
      debugPrint('rejectModification: START - Rejecting modification with id=$bookingChangeId, reason=$reason');
      debugPrint('rejectModification: Backend expects booking_id to be the booking_changes.id (modification.id)');
      
      final requestBody = {
        'booking_id': bookingChangeId,
        'action': 'reject',
        'reject_reason': reason.isNotEmpty ? reason : null,
      };
      debugPrint('rejectModification: Request body: $requestBody');
      debugPrint('rejectModification: Sending booking_id=$bookingChangeId (this is the booking_changes.id)');
      
      final response = await _apiClient.dio.put(
        '/apartment/acceptOrRejectAReservationModifyIt',
        data: requestBody,
      );
      debugPrint('rejectModification: END - Response status: ${response.statusCode}');
      debugPrint('rejectModification: Response data: ${response.data}');
    } on DioException catch (e) {
      debugPrint('rejectModification: DioException: ${e.message}');
      debugPrint('rejectModification: Response: ${e.response?.data}');
      if (e.response?.statusCode == 404) {
        debugPrint(
          'Endpoint /apartment/acceptOrRejectAReservationModifyIt not found',
        );
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ??
          'Failed to reject modification';
      throw Exception(message);
    }
  }

  /// NEW METHOD: Get booking modifications with timeout guarantee
  /// GET /api/apartment/viewCurrentBookingsThatNeedModification
  /// Returns empty list on 404, throws on other errors
  Future<List<BookingModification>> getBookingModifications() async {
    try {
      debugPrint('getBookingModifications: START - Calling GET /api/apartment/viewCurrentBookingsThatNeedModification');
      
      // Set timeout to prevent infinite loading (12 seconds)
      final response = await _apiClient.dio.get(
        '/apartment/viewCurrentBookingsThatNeedModification',
        options: Options(
          receiveTimeout: const Duration(seconds: 12),
          sendTimeout: const Duration(seconds: 12),
        ),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          debugPrint('getBookingModifications: TIMEOUT after 15 seconds');
          throw Exception('Request timed out. Please try again.');
        },
      );

      debugPrint('getBookingModifications: Response statusCode=${response.statusCode}');
      debugPrint('getBookingModifications: Response data type=${response.data.runtimeType}');
      debugPrint('getBookingModifications: Response data: ${response.data}');

      // Handle 404 as empty state (valid - no modifications found)
      if (response.statusCode == 404) {
        debugPrint('getBookingModifications: 404 response - interpreted as empty modifications');
        final responseData = response.data;
        if (responseData is Map && responseData.containsKey('message')) {
          debugPrint('getBookingModifications: Backend message: ${responseData['message']}');
        }
        return [];
      }

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> modificationsList = [];

        // Handle direct List response (most common)
        if (data is List) {
          modificationsList = data;
          debugPrint('getBookingModifications: PARSING BRANCH - Response is direct List with ${modificationsList.length} items');
        } else if (data is Map) {
          debugPrint('getBookingModifications: Response is Map with keys: ${data.keys.toList()}');
          
          // Check if it's a single modification object (has booking_id and start_date keys)
          if (data.containsKey('booking_id') && data.containsKey('start_date')) {
            debugPrint('getBookingModifications: PARSING BRANCH - Single modification Map detected (has booking_id and start_date)');
            modificationsList = [data];
            debugPrint('getBookingModifications: Wrapped single modification into list (1 item)');
          }
          // Check for wrapped responses with list keys
          else if (data['data'] != null && data['data'] is List) {
            modificationsList = data['data'] as List;
            debugPrint('getBookingModifications: PARSING BRANCH - Found list in "data" key: ${modificationsList.length} items');
          } else if (data['bookings'] != null && data['bookings'] is List) {
            modificationsList = data['bookings'] as List;
            debugPrint('getBookingModifications: PARSING BRANCH - Found list in "bookings" key: ${modificationsList.length} items');
          } else if (data['reservations'] != null && data['reservations'] is List) {
            modificationsList = data['reservations'] as List;
            debugPrint('getBookingModifications: PARSING BRANCH - Found list in "reservations" key: ${modificationsList.length} items');
          }
          // Check for numeric-key map like {"0": {...}, "1": {...}}
          else if (data.keys.every((key) => key is String && int.tryParse(key) != null)) {
            debugPrint('getBookingModifications: PARSING BRANCH - Numeric-key map detected, converting to list');
            modificationsList = data.values.toList();
            debugPrint('getBookingModifications: Converted numeric-key map to list: ${modificationsList.length} items');
          } else {
            debugPrint('getBookingModifications: PARSING BRANCH - No recognizable structure found in Map. Available keys: ${data.keys.toList()}');
            return [];
          }
        } else {
          debugPrint('getBookingModifications: PARSING BRANCH - Unexpected response type: ${data.runtimeType}');
          return [];
        }

        // Parse booking_changes rows into BookingModification objects
        final List<BookingModification> parsedModifications = [];
        for (int i = 0; i < modificationsList.length; i++) {
          try {
            final modification = BookingModification.fromJson(modificationsList[i] as Map<String, dynamic>);
            parsedModifications.add(modification);
            debugPrint('getBookingModifications: Parsed modification $i: id=${modification.id}, booking_id=${modification.bookingId}');
          } catch (e, stackTrace) {
            debugPrint('getBookingModifications: Error parsing modification at index $i: $e');
            debugPrint('Stack trace: $stackTrace');
            debugPrint('Modification data: ${modificationsList[i]}');
            // Continue parsing other modifications even if one fails
          }
        }
        debugPrint('getBookingModifications: END - Successfully parsed ${parsedModifications.length} out of ${modificationsList.length} modifications');
        return parsedModifications;
      } else {
        throw Exception('Failed to load booking modifications: status ${response.statusCode}');
      }
    } on DioException catch (e) {
      debugPrint('getBookingModifications: DioException: statusCode=${e.response?.statusCode}, message=${e.message}');
      debugPrint('getBookingModifications: Response data: ${e.response?.data}');
      // Treat 404 as empty state (not an error)
      if (e.response?.statusCode == 404) {
        debugPrint('getBookingModifications: 404 in DioException - interpreted as empty modifications');
        return [];
      }
      // Re-throw other DioExceptions as real errors
      final errorMessage = e.response?.data['message'] as String? ?? 
                          e.message ?? 
                          'Failed to load booking modifications';
      throw Exception(errorMessage);
    } catch (e, stackTrace) {
      debugPrint('getBookingModifications: Error loading booking modifications: $e');
      debugPrint('Stack trace: $stackTrace');
      // If it's a timeout, rethrow with clear message
      if (e.toString().contains('timeout') || e.toString().contains('Timeout')) {
        rethrow;
      }
      throw Exception('Failed to load booking modifications: $e');
    }
  }

  Future<List<Booking>> getBookingsForApartment(String apartmentId) async {
    try {
      // POST /apartment/getAllBookings with { "apartment_id": 3 }
      final response = await _apiClient.dio.post(
        '/apartment/getAllBookings',
        data: {'apartment_id': apartmentId},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> bookingsList = [];

        if (data is Map && data['bookings'] != null) {
          bookingsList = data['bookings'] is List ? data['bookings'] : [];
        } else if (data is List) {
          bookingsList = data;
        } else if (data is Map && data['data'] != null) {
          bookingsList = data['data'] is List ? data['data'] : [];
        }

        // عربي (سوري): استخرج الحجوزات مع معالجة الأخطاء | EN: Parse bookings with error handling
        final List<Booking> parsedBookings = [];
        for (int i = 0; i < bookingsList.length; i++) {
          try {
            final booking = _parseBooking(bookingsList[i]);
            parsedBookings.add(booking);
          } catch (e, stackTrace) {
            debugPrint('Error parsing booking at index $i: $e');
            debugPrint('Stack trace: $stackTrace');
            debugPrint('Booking data: ${bookingsList[i]}');
            // عربي (سوري): أكمل استخراج الحجوزات الأخرى حتى لو واحد فشل | EN: Continue parsing other bookings even if one fails
          }
        }
        return parsedBookings;
      } else {
        throw Exception('Failed to load bookings');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint(
          'Endpoint /apartment/getAllBookings not found - returning empty list',
        );
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading bookings: $e');
      return [];
    }
  }

  Future<void> ownerCancelBooking(String bookingId) async {
    try {
      // POST /apartment/cancelBooking with { "booking_id": 12 }
      await _apiClient.dio.post(
        '/apartment/cancelBooking',
        data: {'booking_id': bookingId},
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/cancelBooking not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message =
          e.response?.data['message'] as String? ?? 'Failed to cancel booking';
      throw Exception(message);
    }
  }

  Booking _parseBooking(dynamic json) {
    if (json is! Map) {
      throw Exception('Invalid booking data format');
    }

    final data = Map<String, dynamic>.from(json);

    // Normalize field names - backend may return ints, convert to String
    final id = (data['id'] ?? data['booking_id'] ?? '').toString();
    final apartmentId = (data['apartmentId'] ?? data['apartment_id'] ?? '')
        .toString();
    final apartmentImageUrl =
        data['apartmentImageUrl'] ??
        data['apartment_image_url'] ??
        data['apartment']?['image_url'] ??
        '';

    // Parse dates - support multiple formats (backend uses start_date, end_date)
    DateTime checkIn;
    DateTime checkOut;
    try {
      if (data['checkIn'] != null) {
        checkIn = DateTime.parse(data['checkIn'].toString());
      } else if (data['check_in'] != null) {
        checkIn = DateTime.parse(data['check_in'].toString());
      } else if (data['start_date'] != null) {
        checkIn = DateTime.parse(data['start_date'].toString());
      } else {
        throw Exception('checkIn date missing');
      }

      if (data['checkOut'] != null) {
        checkOut = DateTime.parse(data['checkOut'].toString());
      } else if (data['check_out'] != null) {
        checkOut = DateTime.parse(data['check_out'].toString());
      } else if (data['end_date'] != null) {
        checkOut = DateTime.parse(data['end_date'].toString());
      } else {
        throw Exception('checkOut date missing');
      }
    } catch (e) {
      throw Exception('Invalid date format: $e');
    }

    // Backend returns: total_price, number_of_days, apartment_title, user_name
    // Use robust parsers for numeric fields
    final totalPrice = _parseDouble(
      data['totalPrice'] ?? data['total_price'] ?? data['price'] ?? 0,
    );
    final numberOfDays = _parseInt(
      data['number_of_days'] ?? data['numberOfDays'] ?? 0,
    );
    // payment_difference is also a double
    final paymentDifference = _parseDouble(
      data['payment_difference'] ?? data['paymentDifference'] ?? 0.0,
    );
    final apartmentTitle =
        data['apartment_title'] ?? data['apartmentTitle'] ?? '';
    final userName = data['user_name'] ?? data['userName'] ?? '';

    // Status fields: status, payment_status, booking_status, is_active_now
    // All status fields are Strings (not bool)
    final status = _normalizeStatus(
      data['status']?.toString() ??
          data['booking_status']?.toString() ??
          'pending',
    );
    final paymentStatus = data['payment_status']?.toString() ?? 'pending';
    final bookingStatus = data['booking_status']?.toString() ?? status;
    // is_active_now is bool - use robust parser
    final isActiveNow = _parseBool(
      data['is_active_now'] ?? data['isActiveNow'] ?? false,
    );

    final rejectReason =
        data['reject_reason'] ?? data['rejectReason'] ?? data['reason'];
    final cancelReason = data['cancel_reason'] ?? data['cancelReason'];

    // Owner info - backend returns user_id (the booking user, not owner)
    // For booking, owner_id might be in apartment data, but we use user_id as fallback
    // Note: In booking context, user_id is the person who made the booking
    // If we need the apartment owner, it should come from apartment data
    final ownerId =
        (data['ownerId'] ??
                data['owner_id'] ??
                data['user_id'] ?? // Backend returns user_id
                '')
            .toString();
    final ownerName =
        data['owner_name'] ??
        data['ownerName'] ??
        data['user_name'] ??
        (userName.isNotEmpty ? userName : 'Owner');

    DateTime createdAt;
    try {
      if (data['createdAt'] != null) {
        createdAt = DateTime.parse(data['createdAt'].toString());
      } else if (data['created_at'] != null) {
        createdAt = DateTime.parse(data['created_at'].toString());
      } else {
        createdAt = DateTime.now();
      }
    } catch (e) {
      debugPrint('Error parsing createdAt: $e, using current time');
      createdAt = DateTime.now();
    }

    DateTime? modifiedAt;
    if (data['modifiedAt'] != null ||
        data['modified_at'] != null ||
        data['updated_at'] != null) {
      try {
        final dateStr =
            (data['modifiedAt'] ?? data['modified_at'] ?? data['updated_at'])
                .toString();
        modifiedAt = DateTime.parse(dateStr);
      } catch (e) {
        debugPrint('Error parsing modifiedAt: $e');
        modifiedAt = null;
      }
    }

    // Create Booking object with all parsed fields
    return Booking(
      id: id,
      apartmentId: apartmentId,
      apartmentTitle: apartmentTitle.isNotEmpty
          ? apartmentTitle
          : (data['apartment']?['title']?.toString() ?? ''),
      apartmentImageUrl: apartmentImageUrl,
      checkIn: checkIn,
      checkOut: checkOut,
      totalPrice: totalPrice,
      status: status,
      paymentStatus: paymentStatus,
      bookingStatus: bookingStatus,
      rejectReason: rejectReason?.toString(),
      cancelReason: cancelReason?.toString(),
      ownerId: ownerId,
      ownerName: ownerName,
      createdAt: createdAt,
      modifiedAt: modifiedAt,
    );
  }

  String _normalizeStatus(dynamic status) {
    // Backend enum: 'active', 'cancelled', 'completed'
    final statusStr = status.toString().toLowerCase().trim();
    
    // Map to backend enum values
    if (statusStr == 'active') return 'active';
    if (statusStr == 'cancelled' || statusStr == 'canceled') return 'cancelled';
    if (statusStr == 'completed') return 'completed';
    
    // Legacy mappings for backward compatibility
    if (statusStr.contains('pending')) return 'active'; // Treat pending as active
    if (statusStr.contains('approved') || statusStr.contains('accepted')) return 'active';
    if (statusStr.contains('rejected')) return 'cancelled'; // Treat rejected as cancelled
    
    // Default to active if unknown
    return 'active';
  }

  /// Robust bool parser - handles bool, num, String
  bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase().trim();
      return lower == 'true' || lower == '1' || lower == 'yes';
    }
    return false;
  }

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

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
