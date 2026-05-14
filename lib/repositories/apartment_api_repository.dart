import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../core/config/app_config.dart';
import '../models/apartment.dart';

class ApartmentApiRepository {
  final ApiClient _apiClient = ApiClient();

  Future<List<Apartment>> getApartments({
    String? searchQuery,
    String? governorate,
    String? city,
    double? minPrice,
    double? maxPrice,
    int? minRooms,
    int? maxRooms,
    double? minArea,
    double? maxArea,
    int? minBathrooms,
    int? maxBathrooms,
    List<String>? features,
    String? sortBy,
  }) async {
    try {
      final requestData = <String, dynamic>{};
      if (governorate != null && governorate.isNotEmpty) requestData['province'] = governorate;
      if (city != null && city.isNotEmpty) requestData['city'] = city;
      if (minPrice != null) requestData['min_price'] = minPrice.toInt();
      if (maxPrice != null) requestData['max_price'] = maxPrice.toInt();
      if (minRooms != null) requestData['min_rooms'] = minRooms;
      if (maxRooms != null) requestData['max_rooms'] = maxRooms;
      if (minArea != null) requestData['min_area'] = minArea.toInt();
      if (maxArea != null) requestData['max_area'] = maxArea.toInt();
      if (minBathrooms != null) requestData['min_bathrooms'] = minBathrooms;
      if (maxBathrooms != null) requestData['max_bathrooms'] = maxBathrooms;

      debugPrint('getApartments: POST /api/apartment/index');
      debugPrint('getApartments: Request data keys: ${requestData.keys.toList()}');
      debugPrint('getApartments: Request data: $requestData');
      
      final response = await _apiClient.dio.post(
        '/apartment/index',
        data: requestData,
      );

      debugPrint('getApartments: Response statusCode=${response.statusCode}');
      debugPrint('getApartments: Response data type: ${response.data.runtimeType}');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> apartmentsList = [];
        
        if (data is List) {
          apartmentsList = data;
          debugPrint('getApartments: Response is direct List with ${apartmentsList.length} items');
        } else if (data is Map) {
          debugPrint('getApartments: Response is Map with keys: ${data.keys.toList()}');
          if (data['data'] != null && data['data'] is List) {
            apartmentsList = data['data'] as List;
            debugPrint('getApartments: Found list in "data" key: ${apartmentsList.length} items');
            if (data.containsKey('count')) {
              debugPrint('getApartments: Total count: ${data['count']}');
            }
          } else if (data['apartments'] != null && data['apartments'] is List) {
            apartmentsList = data['apartments'] as List;
            debugPrint('getApartments: Found list in "apartments" key: ${apartmentsList.length} items');
          } else {
            debugPrint('getApartments: No list found in response Map. Available keys: ${data.keys.toList()}');
          }
        }

        final parsed = <Apartment>[];
        for (int i = 0; i < apartmentsList.length; i++) {
          try {
            parsed.add(_parseApartment(apartmentsList[i]));
          } catch (e, stackTrace) {
            debugPrint('Error parsing apartment at index $i: $e');
            debugPrint('Stack trace: $stackTrace');
          }
        }
        debugPrint('getApartments: Successfully parsed ${parsed.length} out of ${apartmentsList.length} apartments');
        return parsed;
      } else {
        throw Exception('Failed to load apartments: status ${response.statusCode}');
      }
    } on DioException catch (e) {
      debugPrint('Filter DioException: statusCode=${e.response?.statusCode}, message=${e.message}');
      debugPrint('Response data: ${e.response?.data}');
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/index not found - returning empty list');
        return [];
      }
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('Error loading apartments: $e');
      debugPrint('Stack trace: $stackTrace');
      return [];
    }
  }

  Future<Apartment?> getApartmentById(String id) async {
    try {
      final formData = FormData.fromMap({
        'apartment_id': id,
      });

      final response = await _apiClient.dio.post(
        '/apartment/show',
        data: formData,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        Map<String, dynamic> apartmentJson = {};
        
        if (data is Map) {
          apartmentJson = Map<String, dynamic>.from(data);
        } else if (data is Map && data['data'] != null) {
          apartmentJson = data['data'] is Map ? Map<String, dynamic>.from(data['data'] as Map) : {};
        } else if (data is Map && data['apartment'] != null) {
          apartmentJson = data['apartment'] is Map ? Map<String, dynamic>.from(data['apartment'] as Map) : {};
        }

        if (apartmentJson.isEmpty) return null;
        return _parseApartment(apartmentJson);
      } else {
        throw Exception('Failed to load apartment');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/show not found');
        return null;
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading apartment: $e');
      return null;
    }
  }

  Future<bool> isFavorite(String apartmentId) async {
    try {
      final formData = FormData.fromMap({
        'apartment_id': apartmentId,
      });

      final response = await _apiClient.dio.post(
        '/fav/isFavorite',
        data: formData,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map) {
          return data['isFavorite'] as bool? ?? false;
        }
        return false;
      } else {
        return false;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /fav/isFavorite not found - returning false');
        return false;
      }
      debugPrint('Error checking favorite status: $e');
      return false;
    } catch (e) {
      debugPrint('Error checking favorite status: $e');
      return false;
    }
  }

  Future<void> toggleFavorite(String apartmentId) async {
    try {
      final formData = FormData.fromMap({
        'apartment_id': apartmentId,
      });

      await _apiClient.dio.post(
        '/fav/toggle',
        data: formData,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /fav/toggle not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message = e.response?.data['message'] as String? ?? 'Failed to toggle favorite';
      throw Exception(message);
    }
  }

  Future<List<Apartment>> getFavorites() async {
    try {
      final response = await _apiClient.dio.get('/user/viewFavorites');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> favoritesList = [];
        
        if (data is List) {
          favoritesList = data;
        } else if (data is Map && data['data'] != null) {
          favoritesList = data['data'] is List ? data['data'] : [];
        } else if (data is Map && data['favorites'] != null) {
          favoritesList = data['favorites'] is List ? data['favorites'] : [];
        }

        return favoritesList.map((json) => _parseApartment(json, isFavorite: true)).toList();
      } else {
        throw Exception('Failed to load favorites');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /user/viewFavorites not found - returning empty list');
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading favorites: $e');
      return [];
    }
  }

  // عربي (سوري): دوال المالك | EN: Owner methods
  Future<List<Apartment>> getMyProperties() async {
    try {
      final response = await _apiClient.dio.get('/user/viewApartments');

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> propertiesList = [];
        
        if (data is List) {
          propertiesList = data;
        } else if (data is Map && data['data'] != null) {
          propertiesList = data['data'] is List ? data['data'] : [];
        } else if (data is Map && data['apartments'] != null) {
          propertiesList = data['apartments'] is List ? data['apartments'] : [];
        }

        return propertiesList.map((json) => _parseApartment(json)).toList();
      } else {
        throw Exception('Failed to load properties');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /user/viewApartments not found - returning empty list');
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading properties: $e');
      return [];
    }
  }

  Future<Apartment> createApartment({
    required String title,
    required String governorate,
    required String city,
    String? addressDetails,
    required double area,
    required int rooms,
    required int baths,
    required double pricePerNight,
    String? description,
    List<String>? features,
    List<File>? images,
    required String status, // عربي (سوري): 'active' أو 'non_active' | EN: 'active' or 'non_active'
  }) async {
    try {
      // عربي (سوري): الباك إند يتوقع multipart/form-data لرفع الملفات | EN: Backend expects multipart/form-data for file uploads
      // عربي (سوري): اربط الصور: الأولى => houseimage (مطلوبة)، الثانية => firstroomimage (مطلوبة) | EN: Map images: 1st => houseimage (required), 2nd => firstroomimage (required)
      // عربي (سوري): الثالثة => secroomimage (اختيارية)، الرابعة => thirdroomimage (اختيارية)، الخامسة => bathroomimage (اختيارية) | EN: 3rd => secroomimage (nullable), 4th => thirdroomimage (nullable), 5th => bathroomimage (nullable)
      
      if (images == null || images.isEmpty) {
        throw Exception('At least houseimage and firstroomimage are required');
      }
      if (images.length < 2) {
        throw Exception('At least 2 images are required: houseimage and firstroomimage');
      }

      // عربي (سوري): اعمل form data - استخدم FormData constructor عشان تتعامل مع المصفوفات صح | EN: Build form data - use FormData constructor to properly handle arrays
      final formData = FormData();
      
      // عربي (سوري): ضف الحقول النصية | EN: Add text fields
      formData.fields.addAll([
        MapEntry('title', title),
        MapEntry('province', governorate),
        MapEntry('city', city),
        MapEntry('description', description ?? addressDetails ?? ''),
        MapEntry('price_per_night', pricePerNight.toString()),
        MapEntry('room_count', rooms.toString()),
        MapEntry('bathroom_count', baths.toString()),
        MapEntry('area', area.toInt().toString()),
        MapEntry('status', status),
      ]);
      
      // عربي (سوري): ضف تفاصيل العنوان لو موجودة | EN: Add address details if provided
      if (addressDetails != null && addressDetails.isNotEmpty) {
        formData.fields.add(MapEntry('addressDetails', addressDetails));
      }
      
      // عربي (سوري): ضف الميزات كمصفوفة (Laravel يتوقع features[] للمصفوفات في form-data) | EN: Add features as array (Laravel expects features[] for arrays in form-data)
      if (features != null && features.isNotEmpty) {
        debugPrint('createApartment: Selected features list: $features');
        for (final feature in features) {
          formData.fields.add(MapEntry('features[]', feature));
        }
        debugPrint('createApartment: Added ${features.length} features as features[] fields');
      } else {
        debugPrint('createApartment: No features to send');
      }
      
      // عربي (سوري): ضف الصور: اربطها بأسماء الحقول في الباك إند | EN: Add images: map to backend field names
      formData.files.add(MapEntry(
        'houseimage',
        await MultipartFile.fromFile(images[0].path, filename: 'houseimage.jpg'),
      ));
      formData.files.add(MapEntry(
        'firstroomimage',
        await MultipartFile.fromFile(images[1].path, filename: 'firstroomimage.jpg'),
      ));
      
      // عربي (سوري): ضف الصور الاختيارية | EN: Add optional images
      if (images.length > 2) {
        formData.files.add(MapEntry(
          'secroomimage',
          await MultipartFile.fromFile(images[2].path, filename: 'secroomimage.jpg'),
        ));
      }
      if (images.length > 3) {
        formData.files.add(MapEntry(
          'thirdroomimage',
          await MultipartFile.fromFile(images[3].path, filename: 'thirdroomimage.jpg'),
        ));
      }
      if (images.length > 4) {
        formData.files.add(MapEntry(
          'bathroomimage',
          await MultipartFile.fromFile(images[4].path, filename: 'bathroomimage.jpg'),
        ));
      }
      
      // عربي (سوري): للتشخيص: سجّل كل حقول form data (ما عدا محتوى الملفات) | EN: Debug: log all form data fields (excluding file contents)
      debugPrint('createApartment: FormData fields count: ${formData.fields.length}');
      debugPrint('createApartment: FormData files count: ${formData.files.length}');
      debugPrint('createApartment: FormData fields: ${formData.fields.map((e) => '${e.key}=${e.value}').toList()}');

      debugPrint('createApartment: Sending POST /api/apartment/store');
      debugPrint('createApartment: Features being sent: ${features ?? []}');
      
      final response = await _apiClient.dio.post(
        '/apartment/store',
        data: formData,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        Map<String, dynamic> apartmentJson = {};
        
        if (data is Map) {
          apartmentJson = Map<String, dynamic>.from(data);
        } else if (data is Map && data['data'] != null) {
          apartmentJson = data['data'] is Map ? Map<String, dynamic>.from(data['data'] as Map) : {};
        }

        if (apartmentJson.isEmpty) {
          throw Exception('Invalid response from server');
        }
        return _parseApartment(apartmentJson);
      } else {
        throw Exception('Failed to create apartment');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/store not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message = e.response?.data['message'] as String? ?? 
                     e.response?.data['errors']?.toString() ?? 
                     'Failed to create apartment';
      throw Exception(message);
    }
  }

  Future<Apartment> updateApartment({
    required String apartmentId,
    required String title,
    required String governorate,
    required String city,
    String? addressDetails,
    required double area,
    required int rooms,
    required int baths,
    required double pricePerNight,
    String? description,
    List<String>? features,
    List<File>? images,
  }) async {
    try {
      // عربي (سوري): اعمل form data - استخدم FormData constructor عشان تتعامل مع المصفوفات صح | EN: Build form data - use FormData constructor to properly handle arrays
      final formData = FormData();
      
      // عربي (سوري): ضف الحقول النصية | EN: Add text fields
      formData.fields.addAll([
        MapEntry('apartment_id', apartmentId),
        MapEntry('title', title),
        MapEntry('province', governorate),
        MapEntry('city', city),
        MapEntry('price_per_night', pricePerNight.toString()),
        MapEntry('room_count', rooms.toString()),
        MapEntry('bathroom_count', baths.toString()),
        MapEntry('area', area.toInt().toString()),
        MapEntry('status', 'active'),
      ]);
      
      // عربي (سوري): ضف تفاصيل العنوان لو موجودة | EN: Add address details if provided
      if (addressDetails != null) {
        formData.fields.add(MapEntry('description', addressDetails));
      }
      
      // عربي (سوري): ضف الميزات كمصفوفة (Laravel يتوقع features[] للمصفوفات في form-data) | EN: Add features as array (Laravel expects features[] for arrays in form-data)
      if (features != null && features.isNotEmpty) {
        debugPrint('updateApartment: Selected features list: $features');
        for (final feature in features) {
          formData.fields.add(MapEntry('features[]', feature));
        }
        debugPrint('updateApartment: Added ${features.length} features as features[] fields');
      } else {
        debugPrint('updateApartment: No features to send');
      }
      
      // Add image if provided
      if (images != null && images.isNotEmpty) {
        formData.files.add(MapEntry(
          'Image',
          await MultipartFile.fromFile(images[0].path),
        ));
      }
      
      // عربي (سوري): للتشخيص: سجّل كل حقول form data (ما عدا محتوى الملفات) | EN: Debug: log all form data fields (excluding file contents)
      debugPrint('updateApartment: FormData fields count: ${formData.fields.length}');
      debugPrint('updateApartment: FormData files count: ${formData.files.length}');
      debugPrint('updateApartment: FormData fields: ${formData.fields.map((e) => '${e.key}=${e.value}').toList()}');

      final response = await _apiClient.dio.post(
        '/apartment/update',
        data: formData,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        Map<String, dynamic> apartmentJson = {};
        
        if (data is Map) {
          apartmentJson = Map<String, dynamic>.from(data);
        } else if (data is Map && data['data'] != null) {
          apartmentJson = data['data'] is Map ? Map<String, dynamic>.from(data['data'] as Map) : {};
        }

        if (apartmentJson.isEmpty) {
          throw Exception('Invalid response from server');
        }
        return _parseApartment(apartmentJson);
      } else {
        throw Exception('Failed to update apartment');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/update not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message = e.response?.data['message'] as String? ?? 
                     e.response?.data['errors']?.toString() ?? 
                     'Failed to update apartment';
      throw Exception(message);
    }
  }

  Future<void> deleteApartment(String apartmentId) async {
    try {
      // Backend expects JSON: { "id": 3 }
      await _apiClient.dio.delete(
        '/apartment/delete',
        data: {'id': apartmentId},
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/delete not found');
        throw Exception('الميزة تحتاج دعم من الباك (endpoint غير موجود)');
      }
      final message = e.response?.data['message'] as String? ?? 'Failed to delete apartment';
      throw Exception(message);
    }
  }

  Future<List<Apartment>> getTopRatedApartments() async {
    try {
      final url = '${_apiClient.dio.options.baseUrl}/apartment/getTopRatedApartment';
      debugPrint('Fetching top rated apartments: GET $url');
      
      final response = await _apiClient.dio.get('/apartment/getTopRatedApartment');

      debugPrint('Top rated apartments response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> apartmentsList = [];
        
        // Debug: Print detected keys
        if (data is Map) {
          debugPrint('Response data keys: ${data.keys.toList()}');
        }
        
        // Parse list from response - check multiple possible keys
        // Priority: "apartment" (singular) -> "apartments" (plural) -> "data" -> direct List
        if (data is Map) {
          debugPrint('Response data is Map. Keys: ${data.keys.toList()}');
          
          // Check for "apartment" (singular) first - this is what the API returns
          if (data.containsKey('apartment') && data['apartment'] is List) {
            apartmentsList = data['apartment'] as List;
            debugPrint('✓ Found list in "apartment" key (${apartmentsList.length} items)');
          } else if (data.containsKey('apartments') && data['apartments'] is List) {
            apartmentsList = data['apartments'] as List;
            debugPrint('✓ Found list in "apartments" key (${apartmentsList.length} items)');
          } else if (data.containsKey('data') && data['data'] is List) {
            apartmentsList = data['data'] as List;
            debugPrint('✓ Found list in "data" key (${apartmentsList.length} items)');
          } else {
            debugPrint('✗ No list found in response. Available keys: ${data.keys.toList()}');
            // Try to find any List value
            for (final key in data.keys) {
              if (data[key] is List) {
                debugPrint('Found List in key "$key" but not recognized. Using it anyway.');
                apartmentsList = data[key] as List;
                break;
              }
            }
          }
        } else if (data is List) {
          apartmentsList = data;
          debugPrint('Response data is already a List (${apartmentsList.length} items)');
        } else {
          debugPrint('✗ Response data is neither Map nor List. Type: ${data.runtimeType}');
        }

        debugPrint('Parsed ${apartmentsList.length} top rated apartments');
        
        // Parse each apartment with error handling
        final List<Apartment> parsedApartments = [];
        for (int i = 0; i < apartmentsList.length; i++) {
          try {
            final apartment = _parseApartment(apartmentsList[i]);
            parsedApartments.add(apartment);
          } catch (e, stackTrace) {
            debugPrint('Error parsing apartment at index $i: $e');
            debugPrint('Stack trace: $stackTrace');
            debugPrint('Apartment data: ${apartmentsList[i]}');
            // Continue parsing other apartments even if one fails
          }
        }
        
        debugPrint('Successfully parsed ${parsedApartments.length} out of ${apartmentsList.length} apartments');
        return parsedApartments;
      } else {
        throw Exception('Failed to load top rated apartments');
      }
    } on DioException catch (e) {
      debugPrint('Top rated apartments error: ${e.response?.statusCode} - ${e.message}');
      if (e.response?.statusCode == 401) {
        // Handle 401 gracefully - endpoint may not require auth, or token expired
        debugPrint('401 Unauthorized - returning empty list');
        return [];
      }
      if (e.response?.statusCode == 404) {
        debugPrint('Endpoint /apartment/getTopRatedApartment not found - returning empty list');
        return [];
      }
      rethrow;
    } catch (e) {
      debugPrint('Error loading top rated apartments: $e');
      return [];
    }
  }

  // Helper to parse apartment from JSON (supports both camelCase and snake_case)
  Apartment _parseApartment(dynamic json, {bool isFavorite = false}) {
    if (json is! Map) {
      debugPrint('Invalid apartment data format: expected Map, got ${json.runtimeType}');
      throw Exception('Invalid apartment data format: expected Map');
    }

    final data = Map<String, dynamic>.from(json);
    
    // Normalize field names - support both camelCase and snake_case
    // SAFE parsing: handle null, String, int, double
    final id = (data['id'] ?? data['apartment_id'] ?? '').toString();
    final title = (data['title'] ?? '').toString();
    final governorate = (data['governorate'] ?? data['province'] ?? '').toString();
    final city = (data['city'] ?? '').toString();
    final addressDetails = (data['addressDetails'] ?? data['address_details'] ?? data['description'] ?? '').toString();
    
    // SAFE numeric parsing
    final area = _parseDouble(data['area'] ?? data['area_m2'] ?? 0);
    final rooms = _parseInt(data['rooms'] ?? data['room_count'] ?? 1);
    final baths = _parseInt(data['baths'] ?? data['bathroom_count'] ?? 1);
    final pricePerNight = _parseDouble(data['pricePerNight'] ?? data['price_per_night'] ?? 0);
    final rating = _parseDouble(data['rating'] ?? data['average_rating'] ?? 0);
    final reviewCount = _parseInt(data['reviewCount'] ?? data['ratings_count'] ?? data['review_count'] ?? 0);
    
    // Handle images - backend returns: houseimage, firstroomimage, secroomimage, thirdroomimage, bathroomimage
    String imageUrl = '';
    List<String> images = [];
    final houseImage = data['houseimage']?.toString();
    final firstRoomImage = data['firstroomimage']?.toString();
    final secRoomImage = data['secroomimage']?.toString();
    final thirdRoomImage = data['thirdroomimage']?.toString();
    final bathroomImage = data['bathroomimage']?.toString();
    
    // Resolve all image URLs using the robust resolver
    final resolvedHouseImage = resolveMediaUrl(houseImage);
    final resolvedFirstRoom = resolveMediaUrl(firstRoomImage);
    final resolvedSecRoom = resolveMediaUrl(secRoomImage);
    final resolvedThirdRoom = resolveMediaUrl(thirdRoomImage);
    final resolvedBathroom = resolveMediaUrl(bathroomImage);
    
    // Add resolved URLs to images list (ONLY apartment images, NOT owner profile images)
    // Order: houseimage, firstroomimage, secroomimage, thirdroomimage, bathroomimage
    if (resolvedHouseImage != null) {
      imageUrl = resolvedHouseImage; // Primary image
      images.add(resolvedHouseImage);
    }
    if (resolvedFirstRoom != null) images.add(resolvedFirstRoom);
    if (resolvedSecRoom != null) images.add(resolvedSecRoom);
    if (resolvedThirdRoom != null) images.add(resolvedThirdRoom);
    if (resolvedBathroom != null) images.add(resolvedBathroom);
    
    // DO NOT include owner image or any profile images in the gallery
    
    // Debug log once per apartment (only first image to avoid spam)
    if (kDebugMode && resolvedHouseImage != null) {
      debugPrint('Apartment[$id] Image URLs resolved:');
      debugPrint('  houseimage: $houseImage -> $resolvedHouseImage');
      if (resolvedFirstRoom != null) {
        debugPrint('  firstroomimage: $firstRoomImage -> $resolvedFirstRoom');
      }
    }
    
    // Fallback to old format if new format not found
    if (images.isEmpty) {
      if (data['imageUrl'] != null) {
        final resolved = resolveMediaUrl(data['imageUrl'].toString());
        if (resolved != null) {
          imageUrl = resolved;
          images.add(resolved);
        }
      } else if (data['image_url'] != null) {
        final resolved = resolveMediaUrl(data['image_url'].toString());
        if (resolved != null) {
          imageUrl = resolved;
          images.add(resolved);
        }
      } else if (data['images'] != null && data['images'] is List) {
        images = (data['images'] as List)
            .map((e) => resolveMediaUrl(e.toString()))
            .whereType<String>()
            .toList();
        if (images.isNotEmpty) imageUrl = images[0];
      }
    }
    
    // Handle features - backend can return List or Map
    // SAFE parsing: handle List, Map, String, or null
    List<String> features = [];
    try {
      final featuresData = data['features'];
      if (featuresData != null) {
        if (featuresData is List) {
          // Features is a List: ["WiFi", "Parking", "Air Conditioning"]
          features = featuresData
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          debugPrint('Parsed features as List: $features');
        } else if (featuresData is Map) {
          // Features is a Map: { wifi: true, air_conditioning: true, ... }
          final featuresMap = Map<String, dynamic>.from(featuresData);
          features = featuresMap.entries
              .where((e) => e.value == true || e.value == 'true' || e.value == 1)
              .map((e) => e.key.toString())
              .toList();
          debugPrint('Parsed features as Map: $features');
        } else if (featuresData is String) {
          // Features is a comma-separated string
          features = featuresData
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          debugPrint('Parsed features as String: $features');
        } else {
          debugPrint('Features is unexpected type: ${featuresData.runtimeType}, value: $featuresData');
        }
      }
    } catch (e, stackTrace) {
      debugPrint('Error parsing features: $e');
      debugPrint('Stack trace: $stackTrace');
      features = []; // Safe fallback
    }
    
    // Handle location
    String location = '';
    if (data['location'] != null) {
      location = data['location'].toString();
    } else if (governorate.isNotEmpty && city.isNotEmpty) {
      location = '$governorate، $city';
    }
    
    // Handle owner info - backend returns owner_name, owner_image (if available)
    final ownerId = (data['ownerId'] ?? data['owner_id'] ?? data['user_id'] ?? '').toString();
    final ownerName = data['owner_name'] ?? data['ownerName'] ?? data['user_name'] ?? 'Owner';
    // Check if backend provides owner_image in apartment response
    final ownerImageRaw = data['owner_image'] ?? data['ownerImage'] ?? data['owner_image_url'] ?? data['ownerImageUrl'];
    final ownerImageUrl = ownerImageRaw != null ? resolveMediaUrl(ownerImageRaw.toString()) : null;
    // TODO: If backend does not provide owner_image in apartment response, 
    // we could fetch owner profile by owner_id using a user endpoint (if available)
    // For now, use ownerImageUrl if provided, otherwise fallback to icon

    return Apartment(
      id: id,
      title: title,
      location: location,
      governorate: governorate,
      city: city,
      addressDetails: addressDetails.isEmpty ? null : addressDetails,
      area: area,
      rooms: rooms,
      baths: baths,
      pricePerNight: pricePerNight,
      rating: rating,
      reviewCount: reviewCount,
      imageUrl: imageUrl,
      images: images,
      features: features,
      ownerId: ownerId,
      ownerName: ownerName,
      ownerImageUrl: ownerImageUrl,
      isFavorite: isFavorite || (data['isFavorite'] ?? data['is_favorite'] ?? false),
    );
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


  /// Resolves media URLs from various backend formats to correct full URLs.
  /// 
  /// Handles:
  /// - Full URLs with wrong host (127.0.0.1, localhost) -> replaces with AppConfig server
  /// - Relative paths starting with "/" -> prepends server URL
  /// - Relative paths without "/" -> prepends server URL + "/storage/" (if not already included)
  String? resolveMediaUrl(String? raw) {
    // Return null if null or empty
    if (raw == null || raw.isEmpty) {
      return null;
    }

    // Trim whitespace
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    // Handle full URLs (http:// or https://)
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      try {
        final uri = Uri.parse(trimmed);
        final host = uri.host.toLowerCase();

        // Check if host is localhost or 127.0.0.1
        if (host == '127.0.0.1' || host == 'localhost') {
          // Replace host and port with AppConfig server, keep the same path
          final newUri = uri.replace(
            host: AppConfig.serverIp,
            port: AppConfig.serverPort,
          );
          final resolved = newUri.toString();
          
          if (kDebugMode) {
            debugPrint('resolveMediaUrl: Replaced localhost URL');
            debugPrint('  Original: $trimmed');
            debugPrint('  Resolved: $resolved');
          }
          
          return resolved;
        }

        // Host is not localhost, return as-is
        return trimmed;
      } catch (e) {
        // Invalid URL format, fall through to relative path handling
        if (kDebugMode) {
          debugPrint('resolveMediaUrl: Failed to parse URL: $trimmed, error: $e');
        }
      }
    }

    // Handle relative paths
    if (trimmed.startsWith('/')) {
      // Path starts with "/" -> prepend server URL
      final resolved = 'http://${AppConfig.serverIp}:${AppConfig.serverPort}$trimmed';
      
      if (kDebugMode) {
        debugPrint('resolveMediaUrl: Resolved absolute path');
        debugPrint('  Original: $trimmed');
        debugPrint('  Resolved: $resolved');
      }
      
      return resolved;
    }

    // Path doesn't start with "/" -> prepend server URL + "/storage/"
    // But check if it already includes "storage/" to avoid duplication
    String pathToUse = trimmed;
    if (!trimmed.toLowerCase().contains('storage/')) {
      pathToUse = 'storage/$trimmed';
    }
    
    final resolved = 'http://${AppConfig.serverIp}:${AppConfig.serverPort}/$pathToUse';
    
    if (kDebugMode) {
      debugPrint('resolveMediaUrl: Resolved relative path');
      debugPrint('  Original: $trimmed');
      debugPrint('  Resolved: $resolved');
    }
    
    return resolved;
  }


}

