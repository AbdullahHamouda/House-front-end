import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/apartment.dart';
import '../models/chat_args.dart';
import '../repositories/apartment_repository.dart';
import '../../features/auth/data/auth_repository.dart';
import '../l10n/app_localizations.dart';

class ApartmentDetailsScreen extends StatefulWidget {
  final String apartmentId;

  const ApartmentDetailsScreen({
    super.key,
    required this.apartmentId,
  });

  @override
  State<ApartmentDetailsScreen> createState() => _ApartmentDetailsScreenState();
}

class _ApartmentDetailsScreenState extends State<ApartmentDetailsScreen> {
  final ApartmentRepository _repository = ApartmentRepository();
  final AuthRepository _authRepository = AuthRepository();
  final PageController _pageController = PageController();
  Apartment? _apartment;
  bool _isLoading = true;
  bool _isFavorite = false;
  int _currentImageIndex = 0;
  String? _ownerProfileImageUrl;
  bool _isLoadingOwnerProfile = false;

  @override
  void initState() {
    super.initState();
    _loadApartment();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadApartment() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final apartment = await _repository.getApartmentById(widget.apartmentId);
      // Check favorite state from backend
      final isFavoriteState = await _repository.isFavorite(widget.apartmentId);
      
      if (mounted) {
        setState(() {
          _apartment = apartment;
          _isFavorite = isFavoriteState;
          _isLoading = false;
        });
        
        // Load owner profile image if ownerId is available
        if (apartment != null && apartment.ownerId.isNotEmpty) {
          _loadOwnerProfile(apartment.ownerId);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadOwnerProfile(String ownerId) async {
    if (!mounted || ownerId.isEmpty) return;
    
    setState(() {
      _isLoadingOwnerProfile = true;
    });

    try {
      final ownerProfile = await _authRepository.getUserProfileById(ownerId);
      if (!mounted) return;
      
      setState(() {
        _ownerProfileImageUrl = ownerProfile.fullProfileImageUrl;
        _isLoadingOwnerProfile = false;
      });
    } catch (e) {
      debugPrint('Error loading owner profile: $e');
      if (!mounted) return;
      setState(() {
        _ownerProfileImageUrl = null;
        _isLoadingOwnerProfile = false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    if (_apartment == null) return;

    try {
      await _repository.toggleFavorite(_apartment!.id);
      // Refresh favorite state from backend after toggle
      final isFavoriteState = await _repository.isFavorite(_apartment!.id);
      if (mounted) {
        setState(() {
          _isFavorite = isFavoriteState;
        });
      }
    } catch (e) {
      // Show error but don't update state
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Apartment Details'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_apartment == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Apartment Details'),
        ),
        body: const Center(
          child: Text('Apartment not found'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_apartment!.title),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? Colors.red : null,
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image carousel with swipeable PageView and tap to open gallery
            GestureDetector(
              onTap: () {
                if (_apartment!.imageUrls.isNotEmpty) {
                  context.push(
                    '/gallery',
                    extra: {
                      'imageUrls': _apartment!.imageUrls,
                      'initialIndex': _currentImageIndex,
                    },
                  );
                }
              },
              child: SizedBox(
                height: 250,
                width: double.infinity,
                child: _apartment!.imageUrls.isNotEmpty
                    ? Stack(
                        children: [
                          PageView.builder(
                            controller: _pageController,
                            onPageChanged: (index) {
                              setState(() {
                                _currentImageIndex = index;
                              });
                            },
                            itemCount: _apartment!.imageUrls.length,
                            itemBuilder: (context, index) {
                              final imageUrl = _apartment!.imageUrls[index];
                              return Image.network(
                                imageUrl,
                                height: 250,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    height: 250,
                                    width: double.infinity,
                                    color: theme.colorScheme.surfaceVariant,
                                    child: Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.broken_image_outlined,
                                            size: 64,
                                            color: theme.colorScheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Failed to load image',
                                            style: theme.textTheme.bodySmall?.copyWith(
                                              color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    height: 250,
                                    width: double.infinity,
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
                              );
                            },
                          ),
                          // Image counter
                          if (_apartment!.imageUrls.length > 1)
                            Positioned(
                              bottom: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${_currentImageIndex + 1} / ${_apartment!.imageUrls.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          // Page indicators
                          if (_apartment!.imageUrls.length > 1)
                            Positioned(
                              bottom: 8,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  _apartment!.imageUrls.length,
                                  (index) => Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _currentImageIndex == index
                                          ? Colors.white
                                          : Colors.white.withOpacity(0.4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          // Tap hint
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.fullscreen,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        height: 250,
                        width: double.infinity,
                        color: theme.colorScheme.surfaceVariant,
                        child: Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 64,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _apartment!.title,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            color: Colors.amber,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${_apartment!.rating.toStringAsFixed(1)} (${_apartment!.reviewCount})',
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _apartment!.location,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_apartment!.addressDetails != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _apartment!.addressDetails!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    '${_apartment!.pricePerNight.toStringAsFixed(0)} SYP / ${AppLocalizations.of(context)!.nights}',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Specs
                  Row(
                    children: [
                      _buildSpecChip(
                        context,
                        Icons.square_foot,
                        '${_apartment!.area.toStringAsFixed(0)} ${AppLocalizations.of(context)!.area}',
                      ),
                      const SizedBox(width: 8),
                      _buildSpecChip(
                        context,
                        Icons.bed,
                        '${_apartment!.rooms} ${AppLocalizations.of(context)!.rooms}',
                      ),
                      const SizedBox(width: 8),
                      _buildSpecChip(
                        context,
                        Icons.bathroom,
                        '${_apartment!.baths} ${AppLocalizations.of(context)!.baths}',
                      ),
                    ],
                  ),
                  if (_apartment!.features.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      AppLocalizations.of(context)!.features,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _apartment!.features
                          .map((feature) => Chip(
                                label: Text(feature),
                                avatar: const Icon(Icons.check, size: 16),
                              ))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  // Owner info
                  Card(
                    child: ListTile(
                      leading: _isLoadingOwnerProfile
                          ? CircleAvatar(
                              backgroundColor: theme.colorScheme.primaryContainer,
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    theme.colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            )
                          : CircleAvatar(
                              backgroundColor: theme.colorScheme.primaryContainer,
                              backgroundImage: ((_ownerProfileImageUrl != null && _ownerProfileImageUrl!.isNotEmpty) ||
                                      (_apartment!.ownerImageUrl != null && _apartment!.ownerImageUrl!.isNotEmpty))
                                  ? NetworkImage(_ownerProfileImageUrl ?? _apartment!.ownerImageUrl!)
                                  : null,
                              child: ((_ownerProfileImageUrl == null || _ownerProfileImageUrl!.isEmpty) &&
                                      (_apartment!.ownerImageUrl == null || _apartment!.ownerImageUrl!.isEmpty))
                                  ? Icon(
                                      Icons.person,
                                      color: theme.colorScheme.onPrimaryContainer,
                                    )
                                  : null,
                            ),
                      title: Text(_apartment!.ownerName),
                      subtitle: Text(AppLocalizations.of(context)!.owner),
                      trailing: IconButton(
                        icon: const Icon(Icons.chat_bubble_outline),
                        onPressed: () {
                          // Open chat with apartment owner using ownerId as receiverId
                          if (mounted) {
                            context.push(
                              '/chat',
                              extra: ChatArgs(
                                receiverId: int.parse(_apartment!.ownerId),
                                otherName: _apartment!.ownerName,
                                apartmentId: int.tryParse(_apartment!.id),
                                apartmentTitle: _apartment!.title,
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Book button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        context.push('/book/${_apartment!.id}');
                      },
                      icon: const Icon(Icons.calendar_today),
                      label: Text(AppLocalizations.of(context)!.bookNow),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecChip(BuildContext context, IconData icon, String label) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
