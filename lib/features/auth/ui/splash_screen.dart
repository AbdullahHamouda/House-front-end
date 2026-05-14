import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../core/config/app_config.dart';
import '../data/auth_repository.dart';
import '../../../core/storage/secure_storage_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthRepository _authRepository = AuthRepository();
  final SecureStorageService _storage = SecureStorageService();
  bool _showError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // If forceStartAtLogin is true, always go to login (optionally delete token)
    if (AppConfig.forceStartAtLogin) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // Optionally delete any stored token/demo token
        await _storage.deleteToken();
        if (mounted) {
          context.go('/login');
        }
      });
      return;
    }
    
    if (AppConfig.demoModeDefault) {
      // Skip API check if demo mode is enabled
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/');
        }
      });
    } else {
      _checkAuth();
    }
  }

  Future<void> _checkAuth() async {
    setState(() {
      _showError = false;
      _errorMessage = null;
    });

    try {
      final token = await _authRepository.getToken();

      if (token == null || token.isEmpty) {
        if (kDebugMode) {
          debugPrint('Splash: No token found -> navigating to login');
        }
        if (mounted) {
          context.go('/login');
        }
        return;
      }

      // If demo token and forceStartAtLogin is false, skip API call and go directly to home
      if (token == AppConfig.demoToken && !AppConfig.forceStartAtLogin) {
        if (kDebugMode) {
          debugPrint('Splash: Demo token detected -> navigating to home (/)');
        }
        if (mounted) {
          context.go('/');
        }
        return;
      }

      // Ensure we don't treat demo token as pending
      if (token == AppConfig.demoToken) {
        if (kDebugMode) {
          debugPrint('Splash: Demo token but forceStartAtLogin=true -> navigating to login');
        }
        if (mounted) {
          context.go('/login');
        }
        return;
      }

      // Call POST /user/profile to check status
      try {
        final user = await _authRepository.getProfile();

        if (!mounted) return;

        // Status is already normalized in UserModel.fromJson
        final normalizedStatus = user.status.toLowerCase().trim();

        // Debug: Print fetched profile status
        if (kDebugMode) {
          debugPrint('Splash: Profile fetched successfully');
          debugPrint('  User status: "$normalizedStatus"');
          debugPrint('  User ID: ${user.id}');
          debugPrint('  User name: ${user.firstName} ${user.lastName}');
        }

        // Route based on normalized status
        if (normalizedStatus == 'approved') {
          if (kDebugMode) {
            debugPrint('Splash: Routing decision: APPROVED -> navigating to home (/)');
          }
          context.go('/');
        } else if (normalizedStatus == 'pending') {
          if (kDebugMode) {
            debugPrint('Splash: Routing decision: PENDING -> navigating to pending-approval');
          }
          // Navigate to pending approval without password (from cold start)
          context.go('/pending-approval');
        } else if (normalizedStatus == 'rejected') {
          if (kDebugMode) {
            debugPrint('Splash: Routing decision: REJECTED -> navigating to rejected screen');
          }
          context.go('/rejected', extra: user.rejectReason);
        } else {
          // Unknown status - go to login
          if (kDebugMode) {
            debugPrint('Splash: Routing decision: UNKNOWN STATUS "$normalizedStatus" -> navigating to login');
          }
          context.go('/login');
        }
      } on DioException catch (e) {
        // Handle Dio errors (timeout, connection, etc.)
        if (!mounted) return;

        String errorMsg = 'Connection failed';
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout) {
          errorMsg = 'Request timeout. Please check your connection.';
        } else if (e.type == DioExceptionType.connectionError) {
          errorMsg = 'Cannot connect to server. Please check your network.';
        } else if (e.response?.statusCode == 401) {
          // Unauthorized - delete token and go to login
          await _authRepository.logout();
          if (mounted) {
            context.go('/login');
          }
          return;
        }

        setState(() {
          _showError = true;
          _errorMessage = errorMsg;
        });
      } catch (e) {
        // If /me fails (any other error), show error screen
        if (!mounted) return;

        setState(() {
          _showError = true;
          _errorMessage = 'Failed to connect. Please try again.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _showError = true;
          _errorMessage = 'An error occurred. Please try again.';
        });
      }
    }
  }

  Future<void> _handleDemoMode() async {
    // Save demo token and go to main shell
    await _storage.saveToken(AppConfig.demoToken);
    if (mounted) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_showError) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 80,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 24),
                Text(
                  'Connection Error',
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage ?? 'Failed to connect to server',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                ElevatedButton.icon(
                  onPressed: _checkAuth,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _handleDemoMode,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Continue in Demo Mode'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

