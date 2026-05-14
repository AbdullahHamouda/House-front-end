import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../l10n/app_localizations.dart';
import '../providers/theme_provider.dart';
import '../providers/locale_provider.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/models/user_model.dart';
import '../core/config/app_config.dart';
import '../core/storage/secure_storage_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthRepository _authRepository = AuthRepository();
  final SecureStorageService _storage = SecureStorageService();
  UserModel? _user;
  bool _isLoading = true;
  bool _isNetworkError = false;
  bool _isDemoMode = false;

  @override
  void initState() {
    super.initState();
    _checkDemoModeAndLoadData();
  }

  Future<void> _checkDemoModeAndLoadData() async {
     final token = await _storage.getToken();
    final isDemo = token == AppConfig.demoToken;
    
    if (mounted) {
      setState(() {
        _isDemoMode = isDemo;
        _isLoading = true;
        _isNetworkError = false;
      });
    }

    // If demo mode, don't call API
    if (isDemo) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    // Real token - call POST /user/profile
    await _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final user = await _authRepository.getProfile();
      if (mounted) {
        setState(() {
          _user = user;
          _isLoading = false;
          _isNetworkError = false;
        });
      }
    } on DioException catch (e) {
      // Handle network/timeout errors and auth errors
      if (mounted) {
        // If 401/403, clear token and go to login
        if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
          await _authRepository.logout();
          if (mounted) {
            context.go('/login');
          }
          return;
        }
        
        // Other network errors - show error view
        setState(() {
          _isLoading = false;
          _isNetworkError = true;
        });
      }
    } catch (e) {
      // Handle other errors - if it's an "Unauthorized" exception, go to login
      if (e.toString().contains('Unauthorized')) {
        await _authRepository.logout();
        if (mounted) {
          context.go('/login');
        }
        return;
      }
      
      // Other errors - show error view
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isNetworkError = true;
        });
      }
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    await _authRepository.logout();
    if (context.mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final localeProvider = Provider.of<LocaleProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.profile),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _isNetworkError
              ? _buildNetworkErrorView(context, theme)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Profile summary
                    _buildProfileSummary(theme),
                    const SizedBox(height: 16),
                    // Edit Profile button (only if not demo mode and user exists)
                    if (!_isDemoMode && _user != null) ...[
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.edit),
                          title: const Text('Edit Profile'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final result = await context.push(
                              '/edit-profile',
                              extra: _user,
                            );
                            // Reload profile if edit was successful
                            if (result == true) {
                              await _loadUserData();
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    // My Bookings
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.calendar_today),
                        title: const Text('My Bookings'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          context.push('/bookings');
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Settings
                    _buildSettingsSection(
                      context,
                      theme,
                      localizations,
                      themeProvider,
                      localeProvider,
                    ),
                    const SizedBox(height: 16),
                    // Logout
                    _buildLogoutButton(context, theme),
                  ],
                ),
    );
  }

  Widget _buildProfileSummary(ThemeData theme) {
    // Demo mode profile
    if (_isDemoMode) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.person,
                  size: 40,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Demo User',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Directionality(
                textDirection: ui.TextDirection.ltr,
                child: Text(
                  '\u200E0941234567',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Real user profile
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: theme.colorScheme.primaryContainer,
              backgroundImage: (_user?.fullProfileImageUrl != null && _user!.fullProfileImageUrl!.isNotEmpty)
                  ? NetworkImage(_user!.fullProfileImageUrl!)
                  : null,
              child: (_user?.fullProfileImageUrl == null || _user!.fullProfileImageUrl!.isEmpty)
                  ? Icon(
                      Icons.person,
                      size: 40,
                      color: theme.colorScheme.onPrimaryContainer,
                    )
                  : null,
              onBackgroundImageError: (exception, stackTrace) {
                // Image failed to load - will show default icon
              },
            ),
            const SizedBox(height: 16),
            Text(
              '${_user?.firstName ?? ''} ${_user?.lastName ?? ''}'.trim(),
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Directionality(
              textDirection: ui.TextDirection.ltr,
              child: Text(
                '\u200E${_user?.phone ?? ''}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (_user?.fullIdImageUrl != null) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'ID Image',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _user!.fullIdImageUrl!,
                  key: ValueKey(_user!.fullIdImageUrl), // Stable key to prevent flicker
                  height: 150,
                  fit: BoxFit.cover,
                  cacheWidth: 300, // Cache at specific width to prevent reload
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
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: 150,
                      color: theme.colorScheme.surfaceVariant,
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSection(
    BuildContext context,
    ThemeData theme,
    AppLocalizations localizations,
    ThemeProvider themeProvider,
    LocaleProvider localeProvider,
  ) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.settings),
            title: Text(localizations.settings),
            trailing: const Icon(Icons.chevron_right),
          ),
          Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.dark_mode),
            title: Text(localizations.theme),
            subtitle: Text(
              themeProvider.isDarkMode
                  ? localizations.dark
                  : localizations.light,
            ),
            trailing: Switch(
              value: themeProvider.isDarkMode,
              onChanged: (value) {
                themeProvider.toggleTheme();
              },
            ),
          ),
          Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(localizations.language),
            subtitle: Text(
              localeProvider.isArabic
                  ? localizations.arabic
                  : localizations.english,
            ),
            trailing: Switch(
              value: localeProvider.isArabic,
              onChanged: (value) {
                localeProvider.toggleLocale();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, ThemeData theme) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.logout, color: Colors.red),
        title: const Text(
          'Logout',
          style: TextStyle(color: Colors.red),
        ),
        onTap: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Logout'),
              content: const Text('Are you sure you want to logout?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _handleLogout(context);
                  },
                  child: const Text('Logout'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildNetworkErrorView(BuildContext context, ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off,
              size: 64,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 24),
            Text(
              'Server is offline',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Unable to load profile data. Please check your connection.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _isNetworkError = false;
                    });
                    _loadUserData();
                  },
                  child: const Text('Retry'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () => _handleLogout(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  child: const Text('Logout'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

