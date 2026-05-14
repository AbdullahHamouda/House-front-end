import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../l10n/app_localizations.dart';
import '../data/auth_repository.dart';
import '../models/user_model.dart';

class EditProfileScreen extends StatefulWidget {
  final UserModel user;

  const EditProfileScreen({
    super.key,
    required this.user,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthRepository _authRepository = AuthRepository();
  final SecureStorageService _storage = SecureStorageService();
  
  File? _profileImage;
  DateTime? _selectedBirthDate;
  bool _isLoading = false;
  bool _isDemoMode = false;
  bool _isApproved = false;
  bool _isChangingPassword = false;
  Map<String, String> _fieldErrors = {}; // Field-level error messages

  @override
  void initState() {
    super.initState();
    _checkDemoMode();
    _firstNameController.text = widget.user.firstName;
    _lastNameController.text = widget.user.lastName;
    _isApproved = widget.user.status.toLowerCase() == 'approved';
    
    // Parse existing birthDate if available
    if (widget.user.birthDate != null && widget.user.birthDate!.isNotEmpty) {
      try {
        _selectedBirthDate = DateTime.parse(widget.user.birthDate!);
      } catch (e) {
        // Invalid date format, ignore
      }
    }
    
    // Listen to password fields to detect if user is changing password
    _currentPasswordController.addListener(_checkPasswordChange);
    _newPasswordController.addListener(_checkPasswordChange);
    _confirmPasswordController.addListener(_checkPasswordChange);
  }
  
  void _checkPasswordChange() {
    final isChanging = _currentPasswordController.text.isNotEmpty ||
        _newPasswordController.text.isNotEmpty ||
        _confirmPasswordController.text.isNotEmpty;
    if (_isChangingPassword != isChanging) {
      setState(() {
        _isChangingPassword = isChanging;
      });
    }
  }

  Future<void> _checkDemoMode() async {
    final token = await _storage.getToken();
    final isDemo = token == AppConfig.demoToken;
    if (mounted) {
      setState(() {
        _isDemoMode = isDemo;
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (_isDemoMode) {
      if (mounted) {
        final localizations = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizations.demoModeNotAvailable),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Validate birthDate is before today
    if (_selectedBirthDate != null) {
      final today = DateTime.now();
      final selectedDate = DateTime(_selectedBirthDate!.year, _selectedBirthDate!.month, _selectedBirthDate!.day);
      final todayDate = DateTime(today.year, today.month, today.day);
      
      if (selectedDate.isAfter(todayDate) || selectedDate.isAtSameMomentAs(todayDate)) {
        final localizations = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizations.birthDateMustBeBeforeToday),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
      _fieldErrors = {}; // Clear previous errors
    });

    try {
      // Determine which fields have changed
      final firstNameChanged = _firstNameController.text.trim() != widget.user.firstName;
      final lastNameChanged = _lastNameController.text.trim() != widget.user.lastName;
      
      // Check if birthDate changed
      String? originalBirthDateStr;
      if (widget.user.birthDate != null && widget.user.birthDate!.isNotEmpty) {
        try {
          final originalDate = DateTime.parse(widget.user.birthDate!);
          originalBirthDateStr = DateFormat('yyyy-MM-dd').format(originalDate);
        } catch (e) {
          // Invalid original date, treat as changed if new one is selected
        }
      }
      String? newBirthDateStr;
      if (_selectedBirthDate != null) {
        newBirthDateStr = DateFormat('yyyy-MM-dd').format(_selectedBirthDate!);
      }
      final birthDateChanged = newBirthDateStr != originalBirthDateStr;
      
      // Only send changed fields
      String? firstNameToSend;
      String? lastNameToSend;
      String? birthDateToSend;
      
      if (firstNameChanged) {
        firstNameToSend = _firstNameController.text.trim();
      }
      if (lastNameChanged) {
        lastNameToSend = _lastNameController.text.trim();
      }
      if (birthDateChanged && newBirthDateStr != null) {
        birthDateToSend = newBirthDateStr;
      }
      
      // Password fields only if user is changing password
      String? currentPasswordToSend;
      String? newPasswordToSend;
      String? newPasswordConfirmationToSend;
      
      if (_isChangingPassword) {
        currentPasswordToSend = _currentPasswordController.text;
        newPasswordToSend = _newPasswordController.text;
        newPasswordConfirmationToSend = _confirmPasswordController.text;
      }
      
      // At least one field must be changed (or image selected)
      if (!firstNameChanged && 
          !lastNameChanged && 
          !birthDateChanged && 
          _profileImage == null && 
          !_isChangingPassword) {
        final localizations = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizations.noChangesDetected),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }
      
      await _authRepository.updateProfile(
        firstName: firstNameToSend ?? widget.user.firstName,
        lastName: lastNameToSend ?? widget.user.lastName,
        birthDate: birthDateToSend,
        profileImage: _profileImage, // Only send if new image selected
        currentPassword: currentPasswordToSend,
        newPassword: newPasswordToSend,
        newPasswordConfirmation: newPasswordConfirmationToSend,
      );

      if (mounted) {
        final localizations = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizations.profileUpdatedSuccess),
            backgroundColor: Colors.green,
          ),
        );
        context.pop(true); // Return true to indicate success - profile screen will reload
      }
    } catch (e) {
      if (mounted) {
        final localizations = AppLocalizations.of(context)!;
        // Handle field-level errors from backend
        final errorStr = e.toString().replaceFirst('Exception: ', '');
        
        // Check if error contains field-specific messages
        if (errorStr.contains('currentPassword:') || 
            errorStr.toLowerCase().contains('current password') ||
            errorStr.toLowerCase().contains('wrong password')) {
          setState(() {
            _fieldErrors['currentPassword'] = errorStr.contains('currentPassword:') 
                ? errorStr.split('currentPassword:')[1].trim()
                : localizations.wrongCurrentPassword;
          });
          // Trigger validation to show error
          _formKey.currentState?.validate();
        } else if (errorStr.contains('newPassword:') || 
                   errorStr.contains('password_confirmation') ||
                   errorStr.toLowerCase().contains('password mismatch') ||
                   errorStr.toLowerCase().contains('password confirmation')) {
          setState(() {
            _fieldErrors['newPassword'] = errorStr.contains('newPassword:')
                ? errorStr.split('newPassword:')[1].trim()
                : localizations.passwordMismatch;
          });
          // Trigger validation to show error
          _formKey.currentState?.validate();
        } else {
          // Show general error
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorStr),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
  
  Future<void> _selectBirthDate() async {
    final localizations = AppLocalizations.of(context)!;
    final isArabic = localizations.locale.languageCode == 'ar';
    
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now().subtract(const Duration(days: 1)), // Must be before today
      locale: isArabic ? const Locale('ar') : const Locale('en'),
    );
    
    if (picked != null) {
      setState(() {
        _selectedBirthDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.editProfile),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Image
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        backgroundImage: _profileImage != null
                            ? FileImage(_profileImage!)
                            : (widget.user.profileImageUrl != null
                                ? NetworkImage(widget.user.profileImageUrl!)
                                : null) as ImageProvider?,
                        child: _profileImage == null &&
                                widget.user.profileImageUrl == null
                            ? Icon(
                                Icons.person,
                                size: 60,
                                color: theme.colorScheme.onPrimaryContainer,
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor: theme.colorScheme.primary,
                          child: IconButton(
                            icon: const Icon(Icons.camera_alt, size: 20),
                            color: theme.colorScheme.onPrimary,
                            onPressed: _pickImage,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // First Name
                TextFormField(
                  controller: _firstNameController,
                  decoration: InputDecoration(
                    labelText: localizations.firstName,
                    prefixIcon: const Icon(Icons.person),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return localizations.firstNameRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // Last Name
                TextFormField(
                  controller: _lastNameController,
                  decoration: InputDecoration(
                    labelText: localizations.lastName,
                    prefixIcon: const Icon(Icons.person_outline),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return localizations.lastNameRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // Birth Date
                InkWell(
                  onTap: _selectBirthDate,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: localizations.birthDate,
                      prefixIcon: const Icon(Icons.calendar_today),
                      border: const OutlineInputBorder(),
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                    ),
                    child: Text(
                      _selectedBirthDate != null
                          ? DateFormat('yyyy-MM-dd').format(_selectedBirthDate!)
                          : localizations.selectDate,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ),
                if (_selectedBirthDate != null && _selectedBirthDate!.isAfter(DateTime.now().subtract(const Duration(days: 1)))) ...[
                  const SizedBox(height: 4),
                  Text(
                    localizations.birthDateMustBeBeforeToday,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                // Phone (read-only if approved)
                TextFormField(
                  initialValue: widget.user.phone,
                  decoration: InputDecoration(
                    labelText: localizations.phone,
                    prefixIcon: const Icon(Icons.phone),
                    border: const OutlineInputBorder(),
                    suffixIcon: _isApproved
                        ? Icon(
                            Icons.lock,
                            color: theme.colorScheme.onSurfaceVariant,
                          )
                        : null,
                  ),
                  enabled: false,
                  style: TextStyle(
                    color: _isApproved
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                  ),
                ),
                if (_isApproved) ...[
                  const SizedBox(height: 8),
                  Text(
                    localizations.phoneCannotBeEdited,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                // Change Password Section
                Divider(thickness: 2),
                const SizedBox(height: 16),
                Text(
                  localizations.changePassword,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  localizations.changePasswordHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                // Current Password
                TextFormField(
                  controller: _currentPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: localizations.currentPassword,
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['currentPassword'],
                  ),
                  validator: (value) {
                    if (_isChangingPassword && (value == null || value.trim().isEmpty)) {
                      return localizations.currentPasswordRequired;
                    }
                    if (_isChangingPassword && value != null && value.length < 8) {
                      return localizations.passwordMinLength;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // New Password
                TextFormField(
                  controller: _newPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: localizations.newPassword,
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    errorText: _fieldErrors['newPassword'],
                  ),
                  validator: (value) {
                    if (_isChangingPassword && (value == null || value.trim().isEmpty)) {
                      return localizations.newPasswordRequired;
                    }
                    if (_isChangingPassword && value != null && value.length < 8) {
                      return localizations.passwordMinLength;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // Confirm New Password
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: localizations.confirmPassword,
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (_isChangingPassword && (value == null || value.trim().isEmpty)) {
                      return localizations.confirmPasswordRequired;
                    }
                    if (_isChangingPassword && value != null && value != _newPasswordController.text) {
                      return localizations.passwordsDoNotMatch;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                const SizedBox(height: 16),
                // ID Image (read-only if approved)
                if (widget.user.idImageUrl != null) ...[
                  Text(
                    localizations.idImage,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      widget.user.idImageUrl!,
                      height: 150,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 150,
                          color: theme.colorScheme.errorContainer,
                          child: Icon(
                            Icons.broken_image,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        );
                      },
                    ),
                  ),
                  if (_isApproved) ...[
                    const SizedBox(height: 8),
                    Text(
                      localizations.idImageCannotBeEdited,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
                // Save Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(localizations.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

