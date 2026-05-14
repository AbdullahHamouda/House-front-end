import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../core/config/app_config.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../data/auth_repository.dart';

class LoginScreen extends StatefulWidget {
  final String? prefilledPhone;
  
  const LoginScreen({super.key, this.prefilledPhone});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthRepository _authRepository = AuthRepository();
  final SecureStorageService _storage = SecureStorageService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // Prefill phone if provided
    if (widget.prefilledPhone != null) {
      _phoneController.text = widget.prefilledPhone!;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone is required';
    }
    // Phone must be exactly 10 digits (allowing leading zero)
    if (!RegExp(r'^\d{10}$').hasMatch(value)) {
      return 'Phone number must be 10 digits';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    return null;
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final token = await _authRepository.login(
        _phoneController.text.trim(),
        _passwordController.text,
      );

      if (!mounted) return;

      // Debug: Print token saved
      if (kDebugMode) {
        debugPrint('Login successful: Token saved (length: ${token.length})');
      }

      // After login: call profile endpoint to know status and route accordingly
      try {
        final user = await _authRepository.getProfile();
        if (!mounted) return;

        // Status is already normalized in UserModel.fromJson
        final normalizedStatus = user.status.toLowerCase().trim();

        // Debug: Print fetched profile status
        if (kDebugMode) {
          debugPrint('Login: Profile fetched successfully');
          debugPrint('  User status: "$normalizedStatus"');
          debugPrint('  User ID: ${user.id}');
          debugPrint('  User name: ${user.firstName} ${user.lastName}');
        }

        // Route based on normalized status
        if (normalizedStatus == 'approved') {
          if (kDebugMode) {
            debugPrint('Routing decision: APPROVED -> navigating to home (/)');
          }
          context.go('/');
        } else if (normalizedStatus == 'pending') {
          if (kDebugMode) {
            debugPrint('Routing decision: PENDING -> navigating to pending-approval');
          }
          context.go('/pending-approval');
        } else if (normalizedStatus == 'rejected') {
          if (kDebugMode) {
            debugPrint('Routing decision: REJECTED -> navigating to rejected screen');
          }
          context.go('/rejected', extra: user.rejectReason);
        } else {
          // Unknown status - default to home
          if (kDebugMode) {
            debugPrint('Routing decision: UNKNOWN STATUS "$normalizedStatus" -> defaulting to home');
          }
          context.go('/');
        }
      } catch (e) {
        // If profile call fails, still navigate to home (login was successful)
        if (kDebugMode) {
          debugPrint('Profile call failed after login: $e -> navigating to home');
        }
        if (mounted) {
          context.go('/');
        }
      }
    } on DioException catch (e) {
      if (!mounted) return;

      // Handle backend response errors
      if (e.response != null) {
        final statusCode = e.response?.statusCode;
        final message = e.response?.data['message'] as String? ?? 
            e.response?.data['errors']?.toString() ?? 
            'Login failed';
        
        String arabicMessage;
        
        // Check status code and message to determine error type
        if (statusCode == 401) {
          arabicMessage = 'رقم الهاتف أو كلمة المرور غير صحيحة';
        } else if (statusCode == 403 || statusCode == 422) {
          final msgLower = message.toLowerCase();
          if (msgLower.contains('pending')) {
            arabicMessage = 'حسابك قيد المراجعة من الإدارة';
          } else if (msgLower.contains('rejected') || msgLower.contains('reject')) {
            arabicMessage = 'تم رفض الحساب من الإدارة';
          } else {
            arabicMessage = message;
          }
        } else {
          arabicMessage = message;
        }
        
        _showErrorDialogMessage(arabicMessage);
      } else {
        _showErrorDialogMessage('Network error: ${e.message}');
      }
    } catch (e) {
      if (!mounted) return;
      
      // Extract error message
      String errorMsg = e.toString().replaceFirst('Exception: ', '');
      
      // Check if it's a pending/rejected exception
      if (errorMsg.startsWith('PENDING:')) {
        _showErrorDialogMessage('حسابك قيد المراجعة من الإدارة');
      } else if (errorMsg.startsWith('REJECTED:')) {
        _showErrorDialogMessage('تم رفض الحساب من الإدارة');
      } else {
        _showErrorDialogMessage(errorMsg);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showErrorDialogMessage(String message) async {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('خطأ في تسجيل الدخول'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }


  Future<void> _handleDemoMode() async {
    await _storage.saveToken(AppConfig.demoToken);
    if (mounted) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                Icon(
                  Icons.lock_outline,
                  size: 80,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 32),
                Text(
                  'Welcome Back',
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to continue',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                Directionality(
                  textDirection: ui.TextDirection.ltr,
                  child: TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone',
                      hintText: '0941234567',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.left,
                    maxLength: 10,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: _validatePhone,
                    enabled: !_isLoading,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                  obscureText: _obscurePassword,
                  validator: _validatePassword,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Login'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _isLoading ? null : _handleDemoMode,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Continue in Demo Mode'),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                          context.push('/register');
                        },
                  child: const Text('Don\'t have an account? Register'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
