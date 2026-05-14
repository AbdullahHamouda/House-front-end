import '../../../core/config/app_config.dart';

class UserModel {
  final int id;
  final String firstName;
  final String lastName;
  final String phone;
  final String status; // pending, approved, rejected
  final String? rejectReason;
  final String? profileImageUrl;
  final String? idImageUrl;
  final String? birthDate;

  UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.status,
    this.rejectReason,
    this.profileImageUrl,
    this.idImageUrl,
    this.birthDate,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Backend returns camelCase: firstName, lastName, phone, status, image, birthDate, idImage
    // Read status from 'status' key - DO NOT default to 'pending' if missing (treat as error)
    final statusValue = json['status'] as String? ?? 
        json['Status'] as String?;
    
    // Normalize status: trim and convert to lowercase
    // If status is missing, throw error (don't default to pending)
    if (statusValue == null || statusValue.toString().trim().isEmpty) {
      throw Exception('Status field missing in user profile response');
    }
    final normalizedStatus = statusValue.toString().trim().toLowerCase();
    
    // Handle reject reason in multiple formats
    final rejectReasonValue = json['reject_reason'] as String? ??
        json['rejectReason'] as String? ??
        json['reason'] as String?;
    
    // Image fields: backend returns path strings (may be full URL or relative path)
    // Backend uses 'image' (not 'profileImageUrl') and 'idImage' (not 'idImageUrl')
    final imageValue = json['image'] as String?;
    final idImageValue = json['idImage'] as String?;
    
    return UserModel(
      id: json['id'] as int? ?? 0,
      firstName: json['firstName'] as String? ?? 
          json['first_name'] as String? ?? '',
      lastName: json['lastName'] as String? ?? 
          json['last_name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      status: normalizedStatus,
      rejectReason: rejectReasonValue,
      profileImageUrl: imageValue,
      idImageUrl: idImageValue,
      birthDate: json['birthDate'] as String? ?? 
          json['birth_date'] as String?,
    );
  }

  // Helper to build full image URL
  String? get fullProfileImageUrl => buildImageUrl(profileImageUrl);
  String? get fullIdImageUrl => buildImageUrl(idImageUrl);
}

// Helper function to build full image URL
// Handles 127.0.0.1/localhost replacement and relative paths
String? buildImageUrl(String? imagePath) {
  if (imagePath == null || imagePath.isEmpty) return null;
  
  final trimmed = imagePath.trim();
  if (trimmed.isEmpty) return null;
  
  // If already a full URL
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    try {
      final uri = Uri.parse(trimmed);
      final host = uri.host.toLowerCase();
      
      // If host is 127.0.0.1 or localhost, replace with AppConfig server
      if (host == '127.0.0.1' || host == 'localhost') {
        final newUri = uri.replace(
          host: AppConfig.serverIp,
          port: AppConfig.serverPort,
        );
        return newUri.toString();
      }
      
      // Otherwise return as is
      return trimmed;
    } catch (e) {
      // Invalid URL format, fall through to relative path handling
    }
  }
  
  // Relative path: prefix with server URL
  if (trimmed.startsWith('/')) {
    return 'http://${AppConfig.serverIp}:${AppConfig.serverPort}$trimmed';
  }
  
  // Relative path without leading slash: prefix with storage base URL
  return '${AppConfig.storageBaseUrl}$trimmed';
}

