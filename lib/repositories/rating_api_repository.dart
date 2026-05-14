import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/rating.dart';

class RatingApiRepository {
  final ApiClient _apiClient = ApiClient();

  Future<List<Rating>> getRatingsForApartment(String apartmentId) async {
    try {
      // POST /apartment/getAllReviews with { "apartment_id": 3 }
      final response = await _apiClient.dio.post(
        '/apartment/getAllReviews',
        data: {
          'apartment_id': apartmentId,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> reviewsList = [];
        
        if (data is Map && data['reviews'] != null) {
          reviewsList = data['reviews'] is List ? data['reviews'] : [];
        } else if (data is List) {
          reviewsList = data;
        } else if (data is Map && data['data'] != null) {
          reviewsList = data['data'] is List ? data['data'] : [];
        }

        return reviewsList.map((json) => _parseRating(json)).toList();
      } else {
        throw Exception('Failed to load reviews');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/getAllReviews not found - returning empty list');
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading reviews: $e');
      return [];
    }
  }

  Future<Rating?> getRatingForBooking(String bookingId) async {
    try {
      // Backend doesn't have a direct endpoint for booking rating
      // May need to check from reviews endpoint
      debugPrint('getRatingForBooking endpoint not found');
      return null;
    } catch (e) {
      debugPrint('Error loading rating: $e');
      return null;
    }
  }

  Future<bool> hasRatedBooking(String bookingId) async {
    try {
      final rating = await getRatingForBooking(bookingId);
      return rating != null;
    } catch (e) {
      return false;
    }
  }

  Future<Rating> createRating({
    required String apartmentId,
    required int rating,
    String? comment,
  }) async {
    try {
      debugPrint('createRating: Creating rating for apartment $apartmentId');
      debugPrint('createRating: Rating: $rating, Comment: ${comment ?? 'none'}');
      
      // POST /api/review/create with { "apartment_id": int, "rating": 1..5, "comment"?: string }
      final apartmentIdInt = int.tryParse(apartmentId);
      final response = await _apiClient.dio.post(
        '/review/create',
        data: {
          'apartment_id': apartmentIdInt ?? apartmentId,
          'rating': rating,
          if (comment != null && comment.isNotEmpty) 'comment': comment,
        },
      );
      
      debugPrint('createRating: Response status: ${response.statusCode}');
      debugPrint('createRating: Response data: ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        Map<String, dynamic> ratingJson = {};
        
        if (data is Map) {
          ratingJson = Map<String, dynamic>.from(data);
        } else if (data is Map && data['data'] != null && data['data'] is Map) {
          ratingJson = Map<String, dynamic>.from(data['data'] as Map);
        }

        if (ratingJson.isEmpty) {
          throw Exception('Invalid response from server');
        }
        return _parseRating(ratingJson);
      } else {
        throw Exception('Failed to create rating');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /rating/store not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message = e.response?.data['message'] as String? ?? 
                     e.response?.data['errors']?.toString() ?? 
                     'Failed to create rating';
      throw Exception(message);
    }
  }

  Future<double> getAverageRating(String apartmentId) async {
    try {
      // Get apartment details which may include average rating
      // For now, return 0 if endpoint not available
      debugPrint('getAverageRating endpoint not found - returning 0');
      return 0.0;
    } catch (e) {
      debugPrint('Error getting average rating: $e');
      return 0.0;
    }
  }

  Rating _parseRating(dynamic json) {
    if (json is! Map) {
      throw Exception('Invalid rating data format');
    }

    final data = Map<String, dynamic>.from(json);
    
    final id = (data['id'] ?? data['rating_id'] ?? DateTime.now().millisecondsSinceEpoch.toString()).toString();
    final apartmentId = (data['apartmentId'] ?? data['apartment_id'] ?? '').toString();
    final bookingId = (data['bookingId'] ?? data['booking_id'] ?? '').toString();
    final userId = (data['userId'] ?? data['user_id'] ?? '').toString();
    final rating = _parseInt(data['rating'] ?? data['stars'] ?? data['score'] ?? 0);
    final comment = data['comment'] ?? data['review'] ?? data['text'];
    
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
      createdAt = DateTime.now();
    }

    return Rating(
      id: id,
      apartmentId: apartmentId,
      bookingId: bookingId,
      userId: userId,
      rating: rating,
      comment: comment?.toString(),
      createdAt: createdAt,
    );
  }

  int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }
}

