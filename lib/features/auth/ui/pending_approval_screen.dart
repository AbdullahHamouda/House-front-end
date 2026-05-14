import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../data/auth_repository.dart';

class PendingApprovalScreen extends StatefulWidget {
  final String? prefilledPhone;
  final String? password; // In-memory only, from register flow
  
  const PendingApprovalScreen({
    super.key, 
    this.prefilledPhone,
    this.password,
  });

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  final AuthRepository _authRepository = AuthRepository();
  final SecureStorageService _storage = SecureStorageService();
  bool _isDemoMode = false;
  String? _userPhone;
  String? _password; // In-memory only, cleared after use
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _checkDemoMode();
    _userPhone = widget.prefilledPhone;
    _password = widget.password; // Store password in-memory only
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

  Future<void> _handleRefreshStatus() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
    });

    try {
      // Get phone from state or try to get from profile if token exists
      String? phoneToCheck = _userPhone;
      
      // If we have a token, try to get status from profile first
      final token = await _storage.getToken();
      if (token != null && token.isNotEmpty && token != AppConfig.demoToken) {
        try {
          final user = await _authRepository.getProfile();
          if (mounted) {
            // Status is already normalized in UserModel.fromJson
            final normalizedStatus = user.status.toLowerCase().trim();
            
            // Debug: Print full response structure
            if (kDebugMode) {
              debugPrint('PendingApproval: Profile fetched successfully');
              debugPrint('  User status: "$normalizedStatus"');
              debugPrint('  User ID: ${user.id}');
              debugPrint('  User name: ${user.firstName} ${user.lastName}');
            }
            
            // Route based on normalized status
            if (normalizedStatus == 'approved') {
              if (kDebugMode) {
                debugPrint('PendingApproval: Routing decision: APPROVED -> handling approval flow');
              }
              // If approved, handle the approval flow (auto-login or redirect to login)
              _handleStatusResponse('approved', user.rejectReason);
            } else if (normalizedStatus == 'pending') {
              if (kDebugMode) {
                debugPrint('PendingApproval: Routing decision: PENDING -> staying on screen');
              }
              _handleStatusResponse('pending', user.rejectReason);
            } else if (normalizedStatus == 'rejected') {
              if (kDebugMode) {
                debugPrint('PendingApproval: Routing decision: REJECTED -> showing rejection dialog');
              }
              _handleStatusResponse('rejected', user.rejectReason);
            } else {
              // Unknown status - show error, don't default to pending
              if (kDebugMode) {
                debugPrint('PendingApproval: ERROR - Unknown status "$normalizedStatus"');
              }
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: Unknown status "$normalizedStatus". Please try again.'),
                    backgroundColor: Colors.red,
                    action: SnackBarAction(
                      label: 'Retry',
                      onPressed: _handleRefreshStatus,
                    ),
                  ),
                );
              }
            }
            return;
          }
        } catch (e) {
          // If profile fails (401, etc.), fall through to statusUser
          if (kDebugMode) {
            debugPrint('PendingApproval: Profile call failed: $e');
          }
          if (e.toString().contains('Unauthorized') || e.toString().contains('Status field missing')) {
            // Token invalid or parsing error - show error snackbar
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error loading profile: ${e.toString().replaceFirst('Exception: ', '')}'),
                  backgroundColor: Colors.red,
                  action: SnackBarAction(
                    label: 'Retry',
                    onPressed: _handleRefreshStatus,
                  ),
                ),
              );
            }
            return;
          }
        }
      }

      // If no token or profile failed, use statusUser endpoint
      if (phoneToCheck == null || phoneToCheck.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Phone number is required to check status'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      final response = await _authRepository.checkUserStatus(phoneToCheck);
      
      // Parse status - support both string and numeric
      String? status;
      if (response['status'] != null) {
        final statusValue = response['status'];
        if (statusValue is String) {
          status = statusValue.toLowerCase();
        } else if (statusValue is int) {
          // 0=pending, 1=approved, 2=rejected
          status = statusValue == 0 ? 'pending' : (statusValue == 1 ? 'approved' : 'rejected');
        }
      } else if (response['user'] != null && response['user']['status'] != null) {
        final statusValue = response['user']['status'];
        if (statusValue is String) {
          status = statusValue.toLowerCase();
        } else if (statusValue is int) {
          status = statusValue == 0 ? 'pending' : (statusValue == 1 ? 'approved' : 'rejected');
        }
      }

      if (status == null) {
        throw Exception('Status not found in response');
      }

      final rejectReason = response['message'] as String? ?? 
                          response['user']?['reject_reason'] as String?;

      if (mounted) {
        _handleStatusResponse(status, rejectReason);
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $errorMsg'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  Future<void> _handleStatusResponse(String status, String? rejectReason) async {
    // Normalize status to lowercase for comparison
    final normalizedStatus = status.toLowerCase().trim();
    
    switch (normalizedStatus) {
      case 'approved':
        // Auto-login if password is available
        if (_password != null && _password!.isNotEmpty && _userPhone != null) {
          try {
            await _authRepository.login(_userPhone!, _password!);
            // Clear password from memory
            _password = null;
            if (mounted) {
              context.go('/'); // Navigate to home, replace stack
            }
          } catch (e) {
            // Login failed - show message and redirect to login
            final errorMsg = e.toString().replaceFirst('Exception: ', '');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Approved but login failed: $errorMsg'),
                  backgroundColor: Colors.orange,
                  duration: const Duration(seconds: 5),
                ),
              );
              // Clear password and redirect to login
              _password = null;
              final phoneParam = _userPhone != null && _userPhone!.isNotEmpty
                  ? '?phone=${Uri.encodeComponent(_userPhone!)}'
                  : '';
              context.go('/login$phoneParam');
            }
          }
        } else {
          // No password available - show message and redirect to login
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Account approved, please login'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3),
              ),
            );
            final phoneParam = _userPhone != null && _userPhone!.isNotEmpty
                ? '?phone=${Uri.encodeComponent(_userPhone!)}'
                : '';
            context.go('/login$phoneParam');
          }
        }
        break;

      case 'pending':
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Still pending'),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 2),
            ),
          );
        }
        break;

      case 'rejected':
        if (mounted) {
          // Show rejection message
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Rejected by admin'),
              content: Text(rejectReason ?? 'Your registration has been rejected.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _password = null; // Clear password
                    context.go('/login');
                  },
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        break;

      default:
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Unknown status: $status'),
              backgroundColor: Colors.orange,
            ),
          );
        }
    }
  }

  Future<void> _handleDemoContinue() async {
    // Ensure demo token is saved and go to home
    await _storage.saveToken(AppConfig.demoToken);
    if (mounted) {
      context.go('/');
    }
  }

  Future<void> _handleLogout() async {
    await _authRepository.logout();
    _password = null; // Clear password from memory
    if (mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pending Approval'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.pending_outlined,
                size: 80,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'Waiting for Admin Approval',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Your request is being processed. Waiting for admin approval.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (_userPhone != null && _userPhone!.isNotEmpty) ...[
                const SizedBox(height: 24),
                Directionality(
                  textDirection: ui.TextDirection.ltr,
                  child: Text(
                    '\u200E$_userPhone',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              const SizedBox(height: 48),
              ElevatedButton.icon(
                onPressed: _isRefreshing ? null : _handleRefreshStatus,
                icon: _isRefreshing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(_isRefreshing ? 'Checking...' : 'Refresh Status'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                ),
              ),
              if (_isDemoMode) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _handleDemoContinue,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Continue to App (Demo)'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextButton(
                onPressed: _handleLogout,
                child: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

