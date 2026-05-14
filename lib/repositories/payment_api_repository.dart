import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';

class PaymentApiRepository {
  final ApiClient _apiClient = ApiClient();

  Future<Map<String, dynamic>> processPayment({
    required String bookingId,
    required double amount,
    required String currency,
    required String paymentMethod,
    required String transactionId,
  }) async {
    try {
      // POST /payment/process
      final response = await _apiClient.dio.post(
        '/payment/process',
        data: {
          'booking_id': bookingId,
          'amount': amount,
          'currency': currency,
          'payment_method': paymentMethod,
          'transaction_id': transactionId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        Map<String, dynamic> paymentJson = {};
        
        if (data is Map) {
          paymentJson = Map<String, dynamic>.from(data);
        } else if (data is Map && data['data'] != null && data['data'] is Map) {
          paymentJson = Map<String, dynamic>.from(data['data'] as Map);
        } else if (data is Map && data['payment'] != null && data['payment'] is Map) {
          paymentJson = Map<String, dynamic>.from(data['payment'] as Map);
        }

        if (paymentJson.isEmpty) {
          throw Exception('Invalid response from server');
        }
        return paymentJson;
      } else {
        throw Exception('Failed to process payment');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /payment/process not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message = e.response?.data['message'] as String? ?? 
                     e.response?.data['errors']?.toString() ?? 
                     'Failed to process payment';
      throw Exception(message);
    }
  }
}

