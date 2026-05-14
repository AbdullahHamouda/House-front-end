import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../storage/secure_storage_service.dart';

class ApiClient {
  late final Dio _dio;
  final SecureStorageService _storage = SecureStorageService();

  ApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        headers: {
          'Accept': 'application/json',
          // عربي (سوري): ما تحط Content-Type يدوي - خلّي Dio يضبطو تلقائي | EN: Do NOT hardcode Content-Type - let Dio set it automatically
        },
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.getToken();
          // عربي (سوري): ضف هيدر Authorization بس لو في توكن وهو مو توكن تجريبي | EN: Only add Authorization header if token exists AND is not demo token
          if (token != null && token != AppConfig.demoToken && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          
          // عربي (سوري): سجّل رابط الطلب (بدون معلومات حساسة) | EN: Log request URL (without sensitive data)
          print('API Request: ${options.method} ${options.uri}');
          
          return handler.next(options);
        },
        onResponse: (response, handler) {
          // عربي (سوري): سجّل الجواب (نظّف المعلومات الحساسة) | EN: Log response (sanitize sensitive data)
          final sanitizedData = _sanitizeResponseData(response.data);
          print('API Response: ${response.statusCode} - $sanitizedData');
          return handler.next(response);
        },
        onError: (error, handler) {
          // عربي (سوري): سجّل جواب الخطأ (نظّف المعلومات الحساسة) | EN: Log error response (sanitize sensitive data)
          if (error.response != null) {
            final sanitizedData = _sanitizeResponseData(error.response?.data);
            print('API Error: ${error.response?.statusCode} - $sanitizedData');
          } else {
            print('API Error: ${error.message}');
          }
          return handler.next(error);
        },
      ),
    );
  }

  //  فنكشن مساعدة لتنظيف بيانات الجواب (شيل كلمات السر)|
  Map<String, dynamic>? _sanitizeResponseData(dynamic data) {
    if (data == null) return null;
    if (data is! Map) return {'data': data.toString()};
    
    final sanitized = Map<String, dynamic>.from(data);
    if (sanitized.containsKey('password')) {
      sanitized['password'] = '***';
    }
    if (sanitized.containsKey('password_confirmation')) {
      sanitized['password_confirmation'] = '***';
    }
    //   Also sanitize nested data
    if (sanitized.containsKey('data') && sanitized['data'] is Map) {
      final nested = Map<String, dynamic>.from(sanitized['data'] as Map);
      if (nested.containsKey('password')) nested['password'] = '***';
      sanitized['data'] = nested;
    }
    return sanitized;
  }

  Dio get dio => _dio;
}
