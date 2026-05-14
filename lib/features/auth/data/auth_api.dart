import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../models/user_model.dart';

class AuthApi {
  final ApiClient _apiClient = ApiClient();

  Future<String> login(String phone, String password) async {
    try {
      final response = await _apiClient.dio.post(
        '/user/login',
        data: {
          'phone': phone,
          'password': password,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // : استخرج التوكن من "token" بس (على حسب المواصفات) |
        final data = response.data;
        if (data is Map) {
          final token = data['token'] as String?;
          if (token == null || token.isEmpty) {
            throw Exception('Token not found in response');
          }
          return token;
        }
        throw Exception('Invalid response format');
      } else {
        throw Exception('Login failed');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        final statusCode = e.response?.statusCode;
        final message = e.response?.data['message'] as String? ??
            e.response?.data['errors']?.toString() ??
            'Login failed';
        
        // عربي (سوري): تعامل مع أخطاء CheckUserStatus middleware (403/401/422 للانتظار/الرفض) | EN: Handle CheckUserStatus middleware errors (403/401/422 for pending/rejected)
        if (statusCode == 403 || statusCode == 401 || statusCode == 422) {
          // عربي (سوري): شوف لو الرسالة تدل على حالة انتظار/رفض | EN: Check if message indicates pending/rejected status
          final msgLower = message.toLowerCase();
          if (msgLower.contains('pending')) {
            throw Exception('PENDING:$message');
          } else if (msgLower.contains('rejected') || msgLower.contains('reject')) {
            throw Exception('REJECTED:$message');
          }
        }
        
        throw Exception(message);
      } else {
        throw Exception('Network error: ${e.message}');
      }
    }
  }

  Future<String> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String birthDate,
    required File profileImage,
    required File idImage,
  }) async {
    try {
      // عربي (سوري): اعمل multipart form data بأسماء المعاملات الدقيقة لـ Laravel | EN: Create multipart form data with exact Laravel parameter names
      final formData = FormData.fromMap({
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'birthDate': birthDate,
        'image': await MultipartFile.fromFile(
          profileImage.path,
          filename: profileImage.path.split('/').last,
        ),
        'idImage': await MultipartFile.fromFile(
          idImage.path,
          filename: idImage.path.split('/').last,
        ),
      });

      // عربي (سوري): اعمل Dio instance جديد مشان تعيد تعريف Content-Type | EN: Create a new Dio instance for this request to override Content-Type
      final dio = Dio(
        BaseOptions(
          baseUrl: _apiClient.dio.options.baseUrl,
          headers: {
            'Accept': 'application/json',
          },
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      final response = await dio.post(
        '/user/Register', // عربي (سوري): R كبيرة على حسب Laravel route | EN: Capital R as per Laravel route
        data: formData,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // عربي (سوري): التسجيل نجح - الباك إند بيرجع رسالة + مستخدم، بدون توكن | EN: Registration successful - backend returns message + user, NO token
        // عربي (سوري): رجع نص فاضي عشان ندل إنه ما في توكن | EN: Return empty string to indicate no token
        return '';
      } else {
        throw Exception('Registration failed');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        // عربي (سوري): استخرج أخطاء التحقق من الباك إند | EN: Parse backend validation errors
        final errors = e.response?.data['errors'];
        String message = 'Registration failed';
        
        if (errors != null) {
          // عربي (سوري): خذ أول رسالة خطأ من أخطاء التحقق | EN: Get first error message from validation errors
          if (errors is Map) {
            final firstErrorKey = errors.keys.first;
            final firstErrorValue = errors[firstErrorKey];
            if (firstErrorValue is List && firstErrorValue.isNotEmpty) {
              message = firstErrorValue[0].toString();
            } else if (firstErrorValue is String) {
              message = firstErrorValue;
            }
          } else {
            message = errors.toString();
          }
        } else {
          message = e.response?.data['message'] as String? ?? 'Registration failed';
        }
        
        throw Exception(message);
      } else {
        throw Exception('Network error: ${e.message}');
      }
    }
  }

  Future<UserModel> getProfile() async {
    try {
      // عربي (سوري): POST /user/profile مع Bearer token (متعامل معو بالـ interceptor) | EN: POST /user/profile with Bearer token (handled by interceptor)
      final response = await _apiClient.dio.post('/user/profile');

      if (response.statusCode == 200) {
        final data = response.data;
        
        // عربي (سوري): للتشخيص: اطبع بنية الجواب الكاملة | EN: Debug: Print full response structure
        if (kDebugMode) {
          debugPrint('getProfile: Response received');
          if (data is Map) {
            debugPrint('  Top-level keys: ${data.keys.toList()}');
            if (data.containsKey('user') && data['user'] is Map) {
              final userData = data['user'] as Map;
              debugPrint('  User object keys: ${userData.keys.toList()}');
              debugPrint('  User status (raw): ${userData['status']}');
            }
          }
        }
        
        // عربي (سوري): الباك إند بيرجع: {user: {id, firstName, lastName, phone, status, ...}} | EN: Backend returns: {user: {id, firstName, lastName, phone, status, ...}}
        // عربي (سوري): استخرج كائن المستخدم من الجواب | EN: Extract user object from response
        Map<String, dynamic> userJson;
        if (data is Map && data.containsKey('user')) {
          userJson = Map<String, dynamic>.from(data['user'] as Map);
          
          // عربي (سوري): للتشخيص: اطبع الحالة المستخرجة | EN: Debug: Print extracted status
          if (kDebugMode) {
            final statusRaw = userJson['status'];
            debugPrint('  Extracted status from user object: $statusRaw');
          }
        } else {
          // عربي (سوري): بديل: فرض إن البيانات هي كائن المستخدم مباشرة | EN: Fallback: assume data is the user object directly
          if (kDebugMode) {
            debugPrint('  WARNING: Response does not have "user" key, using data directly');
          }
          userJson = Map<String, dynamic>.from(data as Map);
        }
        
        return UserModel.fromJson(userJson);
      } else {
        throw Exception('Failed to get user info');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('Unauthorized');
      } else if (e.response != null) {
        final message = e.response?.data['message'] as String? ??
            'Failed to get user info';
        throw Exception(message);
      } else {
        throw Exception('Network error: ${e.message}');
      }
    }
  }

  Future<Map<String, dynamic>> checkUserStatus(String phone) async {
    try {
      final response = await _apiClient.dio.post(
        '/user/statusUser',
        data: {
          'phone': phone,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data is Map) {
          return Map<String, dynamic>.from(data);
        }
        throw Exception('Invalid response format');
      } else {
        throw Exception('Failed to check status');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        final message = e.response?.data['message'] as String? ??
            'Failed to check status';
        throw Exception(message);
      } else {
        throw Exception('Network error: ${e.message}');
      }
    }
  }

  Future<void> logout() async {
    try {
      // عربي (سوري): POST /user/logout مع Bearer token (متعامل معو بالـ interceptor) | EN: POST /user/logout with Bearer token (handled by interceptor)
      await _apiClient.dio.post('/user/logout');
    } catch (_) {
      // عربي (سوري): تجاهل الأخطاء - رح نحذف التوكن محلياً كمان | EN: Ignore errors - we'll delete token locally anyway
    }
  }

  Future<UserModel> updateProfile({
    required String firstName,
    required String lastName,
    String? birthDate,
    File? profileImage,
    String? currentPassword,
    String? newPassword,
    String? newPasswordConfirmation,
  }) async {
    try {
      // عربي (سوري): حدّد لو بدنا multipart (في صورت) | EN: Determine if we need multipart (image provided)
      final needsMultipart = profileImage != null;
      
      if (needsMultipart) {
        // عربي (سوري): اعمل multipart form data - أرسل بس الحقول المقدمة | EN: Create multipart form data - send only provided fields
        final formDataMap = <String, dynamic>{
          'firstName': firstName,
          'lastName': lastName,
          // عربي (سوري): أرسل الصورة كـ MultipartFile (ملف حقيقي، مو نص) | EN: Send image as MultipartFile (real file, not string)
            'image': await MultipartFile.fromFile(
              profileImage.path,
              filename: profileImage.path.split('/').last,
            ),
          // Optional fields - only include if provided
          if (birthDate != null && birthDate.isNotEmpty) 'birthDate': birthDate,
          // Password fields only if user is changing password
          if (currentPassword != null && currentPassword.isNotEmpty)
            'currentPassword': currentPassword,
          if (newPassword != null && newPassword.isNotEmpty)
            'newPassword': newPassword,
          if (newPasswordConfirmation != null && newPasswordConfirmation.isNotEmpty)
            'newPassword_confirmation': newPasswordConfirmation,
        };

        final formData = FormData.fromMap(formDataMap);

        // عربي (سوري): اعمل Dio instance جديد مشان تعيد تعريف Content-Type | EN: Create a new Dio instance for this request to override Content-Type
        final dio = Dio(
          BaseOptions(
            baseUrl: _apiClient.dio.options.baseUrl,
            headers: {
              'Accept': 'application/json',
            },
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
          ),
        );

        // عربي (سوري): ضف auth interceptor (نفس ApiClient) | EN: Add auth interceptor (same as ApiClient)
        final SecureStorageService storage = SecureStorageService();
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) async {
              final token = await storage.getToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
              handler.next(options);
            },
          ),
        );

        final response = await dio.put(
          '/user/updateProfile',
          data: formData,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = response.data;
          // عربي (سوري): تعامل مع الجواب المغلف | EN: Handle wrapped response
          if (data is Map && data.containsKey('user')) {
            return UserModel.fromJson(Map<String, dynamic>.from(data['user'] as Map));
          }
          return UserModel.fromJson(Map<String, dynamic>.from(data as Map));
        } else {
          throw Exception('Failed to update profile');
        }
      } else {
        // عربي (سوري): استخدم JSON للتحديثات النصية بس (بدون صورة) | EN: Use JSON for text-only updates (no image)
        // عربي (سوري): أرسل بس الحقول المقدمة | EN: Send only provided fields
        final requestData = <String, dynamic>{
          'firstName': firstName,
          'lastName': lastName,
          // عربي (سوري): حقول اختيارية - ضفها بس لو موجودة | EN: Optional fields - only include if provided
          if (birthDate != null && birthDate.isNotEmpty) 'birthDate': birthDate,
          // عربي (سوري): حقول كلمة السر بس لو المستخدم عم يغير كلمة السر | EN: Password fields only if user is changing password
          if (currentPassword != null && currentPassword.isNotEmpty)
            'currentPassword': currentPassword,
          if (newPassword != null && newPassword.isNotEmpty)
            'newPassword': newPassword,
          if (newPasswordConfirmation != null && newPasswordConfirmation.isNotEmpty)
            'newPassword_confirmation': newPasswordConfirmation,
        };
        
        final response = await _apiClient.dio.put(
          '/user/updateProfile',
          data: requestData,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = response.data;
          // عربي (سوري): تعامل مع الجواب المغلف | EN: Handle wrapped response
          if (data is Map && data.containsKey('user')) {
            return UserModel.fromJson(Map<String, dynamic>.from(data['user'] as Map));
          }
          return UserModel.fromJson(Map<String, dynamic>.from(data as Map));
        } else {
          throw Exception('Failed to update profile');
        }
      }
    } on DioException catch (e) {
      if (e.response != null) {
        final statusCode = e.response?.statusCode;
        final errors = e.response?.data['errors'];
        final message = e.response?.data['message'] as String?;
        
        // عربي (سوري): تعامل مع أخطاء التحقق على مستوى الحقل (400/422) | EN: Handle field-level validation errors (400/422)
        if ((statusCode == 400 || statusCode == 422) && errors != null && errors is Map) {
          // عربي (سوري): اربط الأخطاء بأسماء الحقول | EN: Map errors to field names
          final errorMap = <String, String>{};
          errors.forEach((key, value) {
            if (value is List && value.isNotEmpty) {
              errorMap[key.toString()] = value[0].toString();
            } else if (value is String) {
              errorMap[key.toString()] = value;
            }
          });
          
          // عربي (سوري): افحص لأخطاء متعلقة بكلمة السر | EN: Check for password-related errors
          if (errorMap.containsKey('currentPassword') || 
              errorMap.containsKey('current_password') ||
              (message != null && (message.toLowerCase().contains('current password') || 
                                   message.toLowerCase().contains('wrong password')))) {
            throw Exception('currentPassword:${errorMap['currentPassword'] ?? errorMap['current_password'] ?? message ?? 'Wrong current password'}');
          }
          if (errorMap.containsKey('newPassword') || 
              errorMap.containsKey('new_password') ||
              errorMap.containsKey('password_confirmation') ||
              (message != null && message.toLowerCase().contains('password'))) {
            throw Exception('newPassword:${errorMap['newPassword'] ?? errorMap['new_password'] ?? errorMap['password_confirmation'] ?? message ?? 'Password validation failed'}');
          }
          
          // عربي (سوري): رجع أول خطأ | EN: Return first error
          if (errorMap.isNotEmpty) {
            throw Exception(errorMap.values.first);
          }
        }
        
        // عربي (سوري): رجع للرسالة أو خطأ عام | EN: Fallback to message or generic error
        throw Exception(message ?? 'Update failed');
      } else {
        throw Exception('Network error: ${e.message}');
      }
    }
  }

  Future<void> deleteProfile() async {
    try {
      await _apiClient.dio.delete('/user/deleteProfile');
    } on DioException catch (e) {
      if (e.response != null) {
        final message = e.response?.data['message'] as String? ?? 'Failed to delete profile';
        throw Exception(message);
      } else {
        throw Exception('Network error: ${e.message}');
      }
    }
  }

  /// عربي (سوري): اجلب ملف المستخدم حسب معرف المستخدم | EN: Get user profile by user ID
  /// عربي (سوري): يحاول GET /user/profile/{id} أولاً، بعدين POST /user/profileById مع {user_id: id} | EN: Tries GET /user/profile/{id} first, then POST /user/profileById with {user_id: id}
  Future<UserModel> getUserProfileById(String userId) async {
    try {
      // عربي (سوري): حاول GET /user/profile/{id} أولاً (خيار أ - مفضل) | EN: Try GET /user/profile/{id} first (option A - preferred)
      try {
        final response = await _apiClient.dio.get('/user/profile/$userId');
        if (response.statusCode == 200) {
          final data = response.data;
          Map<String, dynamic> userJson;
          if (data is Map && data.containsKey('user')) {
            userJson = Map<String, dynamic>.from(data['user'] as Map);
          } else {
            userJson = Map<String, dynamic>.from(data as Map);
          }
          return UserModel.fromJson(userJson);
        }
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) {
          // عربي (سوري): الـ endpoint ما موجود، جرب الخيار ب | EN: Endpoint not found, try option B
          debugPrint('getUserProfileById: GET /user/profile/$userId not found, trying POST /user/profileById');
        } else {
          rethrow;
        }
      }

      // عربي (سوري): حاول POST /user/profileById (خيار ب) | EN: Try POST /user/profileById (option B)
      final response = await _apiClient.dio.post(
        '/user/profileById',
        data: {'user_id': userId},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        Map<String, dynamic> userJson;
        if (data is Map && data.containsKey('user')) {
          userJson = Map<String, dynamic>.from(data['user'] as Map);
        } else {
          userJson = Map<String, dynamic>.from(data as Map);
        }
        return UserModel.fromJson(userJson);
      } else {
        throw Exception('Failed to get user profile');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('Profile endpoint not found for user ID: $userId');
      } else if (e.response != null) {
        final message = e.response?.data['message'] as String? ??
            'Failed to get user profile';
        throw Exception(message);
      } else {
        throw Exception('Network error: ${e.message}');
      }
    }
  }
}

