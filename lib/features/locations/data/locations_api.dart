import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../models/governorate.dart';
import '../models/city.dart';

class LocationsApi {
  final ApiClient _apiClient = ApiClient();

  /// GET /api/governorates
  /// Returns list of governorates
  Future<List<Governorate>> getGovernorates() async {
    try {
      debugPrint('getGovernorates: GET /api/governorates');
      final response = await _apiClient.dio.get('/governorates');

      debugPrint('getGovernorates: Response statusCode=${response.statusCode}');
      debugPrint('getGovernorates: Response data type: ${response.data.runtimeType}');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> governoratesList = [];

        // Handle different response formats
        if (data is List) {
          governoratesList = data;
          debugPrint('getGovernorates: Response is direct List with ${governoratesList.length} items');
        } else if (data is Map && data['data'] != null) {
          governoratesList = data['data'] is List ? data['data'] : [];
          debugPrint('getGovernorates: Found list in "data" key: ${governoratesList.length} items');
        } else if (data is Map && data['governorates'] != null) {
          governoratesList = data['governorates'] is List ? data['governorates'] : [];
          debugPrint('getGovernorates: Found list in "governorates" key: ${governoratesList.length} items');
        } else {
          debugPrint('getGovernorates: No list found in response. Available keys: ${data is Map ? data.keys.toList() : 'N/A'}');
        }

        final result = governoratesList
            .map((json) => Governorate.fromJson(json as Map<String, dynamic>))
            .toList();
        debugPrint('getGovernorates: Successfully parsed ${result.length} governorates');
        return result;
      } else {
        throw Exception('Failed to load governorates: status ${response.statusCode}');
      }
    } on DioException catch (e) {
      debugPrint('getGovernorates: DioException: statusCode=${e.response?.statusCode}, message=${e.message}');
      if (e.response?.statusCode == 404) {
        debugPrint('getGovernorates: 404 - returning empty list');
        return [];
      }
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('getGovernorates: Error loading governorates: $e');
      debugPrint('Stack trace: $stackTrace');
      return [];
    }
  }

  /// POST /api/citiesByGovernorate
  /// Body: { "governorate_id": <int> }
  /// Returns list of cities for the given governorate
  Future<List<City>> getCitiesByGovernorate(int governorateId) async {
    try {
      debugPrint('getCitiesByGovernorate: POST /api/citiesByGovernorate with governorate_id=$governorateId');
      final response = await _apiClient.dio.post(
        '/citiesByGovernorate',
        data: {'governorate_id': governorateId},
      );

      debugPrint('getCitiesByGovernorate: Response statusCode=${response.statusCode}');
      debugPrint('getCitiesByGovernorate: Response data type: ${response.data.runtimeType}');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> citiesList = [];

        // Handle different response formats
        if (data is List) {
          citiesList = data;
          debugPrint('getCitiesByGovernorate: Response is direct List with ${citiesList.length} items');
        } else if (data is Map && data['data'] != null) {
          citiesList = data['data'] is List ? data['data'] : [];
          debugPrint('getCitiesByGovernorate: Found list in "data" key: ${citiesList.length} items');
        } else if (data is Map && data['cities'] != null) {
          citiesList = data['cities'] is List ? data['cities'] : [];
          debugPrint('getCitiesByGovernorate: Found list in "cities" key: ${citiesList.length} items');
        } else {
          debugPrint('getCitiesByGovernorate: No list found in response. Available keys: ${data is Map ? data.keys.toList() : 'N/A'}');
        }

        final result = citiesList
            .map((json) => City.fromJson(json as Map<String, dynamic>))
            .toList();
        debugPrint('getCitiesByGovernorate: Successfully parsed ${result.length} cities');
        return result;
      } else {
        throw Exception('Failed to load cities: status ${response.statusCode}');
      }
    } on DioException catch (e) {
      debugPrint('getCitiesByGovernorate: DioException: statusCode=${e.response?.statusCode}, message=${e.message}');
      if (e.response?.statusCode == 404) {
        debugPrint('getCitiesByGovernorate: 404 - returning empty list');
        return [];
      }
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('getCitiesByGovernorate: Error loading cities: $e');
      debugPrint('Stack trace: $stackTrace');
      return [];
    }
  }
}

