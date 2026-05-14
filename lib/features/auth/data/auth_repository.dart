import 'dart:io';
import '../../../core/config/app_config.dart';
import '../../../core/storage/secure_storage_service.dart';
import 'auth_api.dart';
import '../models/user_model.dart';

class AuthRepository {
  final AuthApi _authApi = AuthApi();
  final SecureStorageService _storage = SecureStorageService();

  Future<String> login(String phone, String password) async {
    final token = await _authApi.login(phone, password);
    await _storage.saveToken(token);
    return token;
  }

  Future<UserModel> getProfile() async {
    return await _authApi.getProfile();
  }

  // Keep getMe() ذ
  Future<UserModel> getMe() async {
    return await getProfile();
  }

  Future<String?> getToken() async {
    return await _storage.getToken();
  }

  Future<String?> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String birthDate,
    required File profileImage,
    required File idImage,
  }) async {
    final token = await _authApi.register(
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      password: password,
      passwordConfirmation: passwordConfirmation,
      birthDate: birthDate,
      profileImage: profileImage,
      idImage: idImage,
    );
    
    // Save token if provided (some APIs return token on registration)
    if (token.isNotEmpty) {
      await _storage.saveToken(token);
      return token;
    }
    return null;
  }

  Future<void> logout() async {
    // Check if we have a real token (not demo token) before calling API
    final token = await _storage.getToken();
    if (token != null && token != AppConfig.demoToken && token.isNotEmpty) {
      // Call real logout endpoint only if real token exists
      try {
        await _authApi.logout();
      } catch (_) {
        // Ignore errors - we'll delete token locally anyway
      }
    }
    // Always delete token locally (including demo token)
    await _storage.deleteToken();
  }

  Future<Map<String, dynamic>> checkUserStatus(String phone) async {
    return await _authApi.checkUserStatus(phone);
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
    return await _authApi.updateProfile(
      firstName: firstName,
      lastName: lastName,
      birthDate: birthDate,
      profileImage: profileImage,
      currentPassword: currentPassword,
      newPassword: newPassword,
      newPasswordConfirmation: newPasswordConfirmation,
    );
  }

  Future<void> deleteProfile() async {
    await _authApi.deleteProfile();
    await _storage.deleteToken();
  }


  Future<UserModel> getUserProfileById(String userId) async {
    return await _authApi.getUserProfileById(userId);
  }
}

