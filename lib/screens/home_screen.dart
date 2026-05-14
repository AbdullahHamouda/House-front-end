import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/apartment.dart';
import '../repositories/apartment_repository.dart';
import '../repositories/notification_repository.dart';
import '../widgets/apartment_card.dart';
import '../l10n/app_localizations.dart';
import '../features/locations/data/locations_api.dart';
import '../features/locations/models/governorate.dart';
import '../features/locations/models/city.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ApartmentRepository _repository = ApartmentRepository();
  final NotificationRepository _notificationRepository = NotificationRepository();
  final LocationsApi _locationsApi = LocationsApi();
  List<Apartment> _allApartments = []; // All apartments from API
  List<Apartment> _displayedApartments = []; // Filtered apartments for display
  bool _isLoading = true;
  String? _errorMessage;
  int _unreadNotificationCount = 0;

  // Filter state
  String? _selectedGovernorate;
  String? _selectedCity;
  String? _otherCity;
  double? _minPrice;
  double? _maxPrice;
  int? _minRooms;
  int? _maxRooms;
  double? _minArea;
  double? _maxArea;
  int? _minBathrooms;
  int? _maxBathrooms;
  List<String> _selectedFeatures = [];
  String? _sortBy;

  // Location data from API
  List<Governorate> _governorates = [];
  Map<int, List<City>> _citiesByGovernorateId = {};
  // Removed: features selection UI removed from filter
  // Removed: sorting UI removed from filter

  @override
  void initState() {
    super.initState();
    _loadApartments();
    _loadGovernorates();
    _loadUnreadCount();
    _searchController.addListener(_applyFilters);
  }
  
  Future<void> _loadUnreadCount() async {
    try {
      final count = await _notificationRepository.getUnreadCount();
      if (!mounted) return;
      setState(() {
        _unreadNotificationCount = count;
      });
    } catch (e) {
      debugPrint('Error loading unread notification count: $e');
    }
  }

  Future<void> _loadGovernorates() async {
    try {
      final governorates = await _locationsApi.getGovernorates();
      if (!mounted) return;
      setState(() {
        _governorates = governorates;
        // Reset selected governorate if it's not in the new list
        if (_selectedGovernorate != null) {
          final found = governorates.any((g) => g.name == _selectedGovernorate);
          if (!found) {
            _selectedGovernorate = null;
            _selectedCity = null;
            _otherCity = null;
          }
        }
      });
    } catch (e) {
      debugPrint('Error loading governorates: $e');
      if (!mounted) return;
      setState(() {
        _governorates = [];
      });
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_applyFilters);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadApartments() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apartments = await _repository.getTopRatedApartments();
      if (!mounted) return;
      
      // Fetch favorite status for each apartment
      final apartmentsWithFavorites = await Future.wait(
        apartments.map((apt) async {
          try {
            final isFavorite = await _repository.isFavorite(apt.id);
            return Apartment(
              id: apt.id,
              title: apt.title,
              location: apt.location,
              governorate: apt.governorate,
              city: apt.city,
              addressDetails: apt.addressDetails,
              area: apt.area,
              rooms: apt.rooms,
              baths: apt.baths,
              pricePerNight: apt.pricePerNight,
              rating: apt.rating,
              reviewCount: apt.reviewCount,
              imageUrl: apt.imageUrl,
              images: apt.images,
              features: apt.features,
              ownerId: apt.ownerId,
              ownerName: apt.ownerName,
              ownerImageUrl: apt.ownerImageUrl,
              isFavorite: isFavorite,
            );
          } catch (e) {
            debugPrint('Error fetching favorite status for apartment ${apt.id}: $e');
            return apt; // Return original apartment if favorite check fails
          }
        }),
      );
      
      if (!mounted) return;
      setState(() {
        _allApartments = apartmentsWithFavorites;
        _isLoading = false;
        _errorMessage = null;
      });
      _applyFilters();
    } catch (e, stackTrace) {
      debugPrint('Error loading apartments: $e');
      debugPrint('Stack trace: $stackTrace');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load apartments. Please try again.';
      });
    }
  }

  Future<void> _applyBackendFilters() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('_applyBackendFilters: START - Building filter request');
      
      final requestData = <String, dynamic>{};
      
      // Use governorate name (not ID) - from selected governorate name
      if (_selectedGovernorate != null && _selectedGovernorate!.isNotEmpty) {
        requestData['province'] = _selectedGovernorate;
        debugPrint('_applyBackendFilters: province=${requestData['province']}');
      }
      
      // Use city name (not ID) - from selected city name or other city
      if (_selectedCity != null && _selectedCity!.isNotEmpty && _selectedCity != 'Other') {
        requestData['city'] = _selectedCity;
        debugPrint('_applyBackendFilters: city=${requestData['city']}');
      } else if (_otherCity != null && _otherCity!.isNotEmpty) {
        requestData['city'] = _otherCity;
        debugPrint('_applyBackendFilters: city (other)=${requestData['city']}');
      }
      
      // Parse numeric fields safely
      if (_minPrice != null) {
        requestData['min_price'] = _minPrice!.toInt();
      }
      if (_maxPrice != null) {
        requestData['max_price'] = _maxPrice!.toInt();
      }
      
      if (_minArea != null) {
        requestData['min_area'] = _minArea!.toInt();
      }
      if (_maxArea != null) {
        requestData['max_area'] = _maxArea!.toInt();
      }
      
      if (_minRooms != null) {
        requestData['min_rooms'] = _minRooms;
      }
      if (_maxRooms != null) {
        requestData['max_rooms'] = _maxRooms;
      }
      
      if (_minBathrooms != null) {
        requestData['min_bathrooms'] = _minBathrooms;
      }
      if (_maxBathrooms != null) {
        requestData['max_bathrooms'] = _maxBathrooms;
      }
      
      debugPrint('_applyBackendFilters: Request data keys: ${requestData.keys.toList()}');
      debugPrint('_applyBackendFilters: Request data: $requestData');
      
      // Call API with all filter parameters including bathrooms
      final apartments = await _repository.getApartments(
        governorate: requestData['province'] as String?,
        city: requestData['city'] as String?,
        minPrice: requestData['min_price'] != null ? (requestData['min_price'] as int).toDouble() : null,
        maxPrice: requestData['max_price'] != null ? (requestData['max_price'] as int).toDouble() : null,
        minArea: requestData['min_area'] != null ? (requestData['min_area'] as int).toDouble() : null,
        maxArea: requestData['max_area'] != null ? (requestData['max_area'] as int).toDouble() : null,
        minRooms: requestData['min_rooms'] as int?,
        maxRooms: requestData['max_rooms'] as int?,
        minBathrooms: requestData['min_bathrooms'] as int?,
        maxBathrooms: requestData['max_bathrooms'] as int?,
      );
      
      debugPrint('_applyBackendFilters: Received ${apartments.length} apartments from API');
      
      // Fetch favorite status for each filtered apartment
      final apartmentsWithFavorites = await Future.wait(
        apartments.map((apt) async {
          try {
            final isFavorite = await _repository.isFavorite(apt.id);
            return Apartment(
              id: apt.id,
              title: apt.title,
              location: apt.location,
              governorate: apt.governorate,
              city: apt.city,
              addressDetails: apt.addressDetails,
              area: apt.area,
              rooms: apt.rooms,
              baths: apt.baths,
              pricePerNight: apt.pricePerNight,
              rating: apt.rating,
              reviewCount: apt.reviewCount,
              imageUrl: apt.imageUrl,
              images: apt.images,
              features: apt.features,
              ownerId: apt.ownerId,
              ownerName: apt.ownerName,
              ownerImageUrl: apt.ownerImageUrl,
              isFavorite: isFavorite,
            );
          } catch (e) {
            debugPrint('Error fetching favorite status for apartment ${apt.id}: $e');
            return apt; // Return original apartment if favorite check fails
          }
        }),
      );
      
      if (!mounted) return;
      
      // Apply search filter client-side (if search query exists)
      List<Apartment> filtered = apartmentsWithFavorites;
      final searchQuery = _searchController.text.trim().toLowerCase();
      if (searchQuery.isNotEmpty) {
        filtered = apartmentsWithFavorites.where((apt) {
          return apt.title.toLowerCase().contains(searchQuery) ||
              apt.city.toLowerCase().contains(searchQuery) ||
              apt.governorate.toLowerCase().contains(searchQuery) ||
              apt.pricePerNight.toString().contains(searchQuery) ||
              apt.area.toString().contains(searchQuery) ||
              apt.rooms.toString().contains(searchQuery);
        }).toList();
        debugPrint('_applyBackendFilters: After search filter: ${filtered.length} apartments');
      }
      
      if (!mounted) return;
      setState(() {
        _allApartments = apartmentsWithFavorites;
        _displayedApartments = filtered;
        _isLoading = false;
        _errorMessage = null;
      });
      debugPrint('_applyBackendFilters: END - Updated UI with ${filtered.length} displayed apartments');
    } catch (e, stackTrace) {
      debugPrint('_applyBackendFilters: ERROR - $e');
      debugPrint('Stack trace: $stackTrace');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        if (_errorMessage!.isEmpty) {
          _errorMessage = 'Failed to load apartments. Please try again.';
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorMessage!),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _applyFilters() {
    List<Apartment> filtered = List.from(_allApartments);

    // Search filter
    final searchQuery = _searchController.text.trim().toLowerCase();
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((apt) {
        return apt.title.toLowerCase().contains(searchQuery) ||
            apt.city.toLowerCase().contains(searchQuery) ||
            apt.governorate.toLowerCase().contains(searchQuery) ||
            apt.pricePerNight.toString().contains(searchQuery) ||
            apt.area.toString().contains(searchQuery) ||
            apt.rooms.toString().contains(searchQuery);
      }).toList();
    }

    // Governorate filter (by name string)
    if (_selectedGovernorate != null && _selectedGovernorate!.isNotEmpty) {
      filtered = filtered
          .where((apt) => apt.governorate == _selectedGovernorate)
          .toList();
    }

    // City filter (by name string)
    if (_selectedCity != null && _selectedCity!.isNotEmpty) {
      final city = _selectedCity == 'Other' ? _otherCity : _selectedCity;
      if (city != null && city.isNotEmpty) {
        filtered = filtered.where((apt) => apt.city == city).toList();
      }
    }

    // Price filter
    if (_minPrice != null) {
      filtered = filtered
          .where((apt) => apt.pricePerNight >= _minPrice!)
          .toList();
    }
    if (_maxPrice != null) {
      filtered = filtered
          .where((apt) => apt.pricePerNight <= _maxPrice!)
          .toList();
    }

    // Rooms filter
    if (_minRooms != null) {
      filtered = filtered.where((apt) => apt.rooms >= _minRooms!).toList();
    }
    if (_maxRooms != null) {
      filtered = filtered.where((apt) => apt.rooms <= _maxRooms!).toList();
    }

    // Area filter
    if (_minArea != null) {
      filtered = filtered.where((apt) => apt.area >= _minArea!).toList();
    }
    if (_maxArea != null) {
      filtered = filtered.where((apt) => apt.area <= _maxArea!).toList();
    }

    // Features filter
    if (_selectedFeatures.isNotEmpty) {
      filtered = filtered.where((apt) {
        return _selectedFeatures.every(
          (feature) => apt.features.contains(feature),
        );
      }).toList();
    }

    // Sort
    if (_sortBy != null) {
      switch (_sortBy) {
        case 'cheapest':
          filtered.sort((a, b) => a.pricePerNight.compareTo(b.pricePerNight));
          break;
        case 'most_expensive':
          filtered.sort((a, b) => b.pricePerNight.compareTo(a.pricePerNight));
          break;
        case 'highest_rated':
          filtered.sort((a, b) => b.rating.compareTo(a.rating));
          break;
        case 'newest':
          // Assuming newer apartments have higher IDs (adjust if needed)
          filtered.sort(
            (a, b) =>
                int.tryParse(b.id)?.compareTo(int.tryParse(a.id) ?? 0) ?? 0,
          );
          break;
      }
    }

    setState(() {
      _displayedApartments = filtered;
    });
  }

  Future<void> _handleFavoriteToggle(String apartmentId) async {
    if (!mounted) return;
    try {
      await _repository.toggleFavorite(apartmentId);
      // Update favorite status immediately without full reload
      final isFavorite = await _repository.isFavorite(apartmentId);
      if (!mounted) return;
      
      setState(() {
        // Update in _allApartments
        final index = _allApartments.indexWhere((apt) => apt.id == apartmentId);
        if (index != -1) {
          final apt = _allApartments[index];
          _allApartments[index] = Apartment(
            id: apt.id,
            title: apt.title,
            location: apt.location,
            governorate: apt.governorate,
            city: apt.city,
            addressDetails: apt.addressDetails,
            area: apt.area,
            rooms: apt.rooms,
            baths: apt.baths,
            pricePerNight: apt.pricePerNight,
            rating: apt.rating,
            reviewCount: apt.reviewCount,
            imageUrl: apt.imageUrl,
            images: apt.images,
            features: apt.features,
            ownerId: apt.ownerId,
            ownerName: apt.ownerName,
            ownerImageUrl: apt.ownerImageUrl,
            isFavorite: isFavorite,
          );
        }
      });
      // Re-apply filters to update displayed list
      _applyFilters();
    } catch (e) {
      debugPrint('Error toggling favorite: $e');
      if (!mounted) return;
      // Don't show error, just log it - user can retry
    }
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _FilterBottomSheet(
        selectedGovernorate: _selectedGovernorate,
        selectedCity: _selectedCity,
        otherCity: _otherCity,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        minRooms: _minRooms,
        maxRooms: _maxRooms,
        minArea: _minArea,
        maxArea: _maxArea,
        minBathrooms: _minBathrooms,
        maxBathrooms: _maxBathrooms,
        governorates: _governorates,
        citiesByGovernorateId: _citiesByGovernorateId,
        locationsApi: _locationsApi,
        onApply: (filters) {
          setState(() {
            _selectedGovernorate = filters['governorate'] as String?;
            _selectedCity = filters['city'] as String?;
            _otherCity = filters['otherCity'] as String?;
            _minPrice = filters['minPrice'] as double?;
            _maxPrice = filters['maxPrice'] as double?;
            _minRooms = filters['minRooms'] as int?;
            _maxRooms = filters['maxRooms'] as int?;
            _minArea = filters['minArea'] as double?;
            _maxArea = filters['maxArea'] as double?;
            _minBathrooms = filters['minBathrooms'] as int?;
            _maxBathrooms = filters['maxBathrooms'] as int?;
          });
          Navigator.pop(context);
          // Apply filters after closing bottom sheet
          _applyBackendFilters();
        },
        onReset: () {
          setState(() {
            _selectedGovernorate = null;
            _selectedCity = null;
            _otherCity = null;
            _minPrice = null;
            _maxPrice = null;
            _minRooms = null;
            _maxRooms = null;
            _minArea = null;
            _maxArea = null;
            _minBathrooms = null;
            _maxBathrooms = null;
          });
          Navigator.pop(context);
          _loadApartments(); // Reload default list
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.appTitle),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () async {
                  await context.push('/notifications');
                  // Reload unread count when returning from notifications screen
                  _loadUnreadCount();
                },
              ),
              if (_unreadNotificationCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      _unreadNotificationCount > 99
                          ? '99+'
                          : '$_unreadNotificationCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: localizations.search,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  setState(() {
                                    _searchController.clear();
                                  });
                                  _applyFilters();
                                },
                              )
                            : null,
                      ),
                      onChanged: (value) {
                        _applyFilters();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.filter_list),
                    onPressed: _showFilterSheet,
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.surfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _errorMessage!,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _errorMessage = null;
                              });
                              _loadApartments();
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : _displayedApartments.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.home_outlined,
                            size: 64,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _allApartments.isEmpty
                                ? 'No top rated apartments found'
                                : 'No apartments match your filters',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _displayedApartments.length,
                      itemBuilder: (context, index) {
                        final apartment = _displayedApartments[index];
                        return ApartmentCard(
                          apartment: apartment,
                          onTap: () {
                            context.push('/apartment/${apartment.id}');
                          },
                          onFavoriteTap: () {
                            _handleFavoriteToggle(apartment.id);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBottomSheet extends StatefulWidget {
  final String? selectedGovernorate;
  final String? selectedCity;
  final String? otherCity;
  final double? minPrice;
  final double? maxPrice;
  final int? minRooms;
  final int? maxRooms;
  final double? minArea;
  final double? maxArea;
  final int? minBathrooms;
  final int? maxBathrooms;
  final List<Governorate> governorates;
  final Map<int, List<City>> citiesByGovernorateId;
  final LocationsApi locationsApi;
  final Function(Map<String, dynamic>) onApply;
  final VoidCallback onReset;

  const _FilterBottomSheet({
    required this.selectedGovernorate,
    required this.selectedCity,
    required this.otherCity,
    required this.minPrice,
    required this.maxPrice,
    required this.minRooms,
    required this.maxRooms,
    required this.minArea,
    required this.maxArea,
    required this.minBathrooms,
    required this.maxBathrooms,
    required this.governorates,
    required this.citiesByGovernorateId,
    required this.locationsApi,
    required this.onApply,
    required this.onReset,
  });

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late String? _governorate;
  late String? _city;
  late String? _otherCity;
  late double? _minPrice;
  late double? _maxPrice;
  late int? _minRooms;
  late int? _maxRooms;
  late double? _minArea;
  late double? _maxArea;
  late int? _minBathrooms;
  late int? _maxBathrooms;
  Governorate? _selectedGovernorateObj;
  City? _selectedCityObj;
  List<City> _cities = [];
  bool _loadingCities = false;
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  final TextEditingController _minRoomsController = TextEditingController();
  final TextEditingController _maxRoomsController = TextEditingController();
  final TextEditingController _minAreaController = TextEditingController();
  final TextEditingController _maxAreaController = TextEditingController();
  final TextEditingController _minBathroomsController = TextEditingController();
  final TextEditingController _maxBathroomsController = TextEditingController();
  final TextEditingController _otherCityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _governorate = widget.selectedGovernorate;
    _city = widget.selectedCity;
    _otherCity = widget.otherCity;
    _minPrice = widget.minPrice;
    _maxPrice = widget.maxPrice;
    _minRooms = widget.minRooms;
    _maxRooms = widget.maxRooms;
    _minArea = widget.minArea;
    _maxArea = widget.maxArea;
    _minBathrooms = widget.minBathrooms;
    _maxBathrooms = widget.maxBathrooms;
    _minPriceController.text = _minPrice?.toStringAsFixed(0) ?? '';
    _maxPriceController.text = _maxPrice?.toStringAsFixed(0) ?? '';
    _minRoomsController.text = _minRooms?.toString() ?? '';
    _maxRoomsController.text = _maxRooms?.toString() ?? '';
    _minAreaController.text = _minArea?.toStringAsFixed(0) ?? '';
    _maxAreaController.text = _maxArea?.toStringAsFixed(0) ?? '';
    _minBathroomsController.text = _minBathrooms?.toString() ?? '';
    _maxBathroomsController.text = _maxBathrooms?.toString() ?? '';
    _otherCityController.text = _otherCity ?? '';

    // Find selected governorate object if name matches
    if (_governorate != null && widget.governorates.isNotEmpty) {
      try {
        _selectedGovernorateObj = widget.governorates.firstWhere(
          (g) => g.name == _governorate,
        );
        if (_selectedGovernorateObj != null) {
          _loadCities(_selectedGovernorateObj!.id);
        }
      } catch (e) {
        // Governorate not found in list, reset to null
        _selectedGovernorateObj = null;
        _governorate = null;
      }
    }
  }

  Future<void> _loadCities(int governorateId) async {
    // Check if already loaded
    if (widget.citiesByGovernorateId.containsKey(governorateId)) {
      setState(() {
        _cities = widget.citiesByGovernorateId[governorateId]!;
        // Try to find selected city - ensure it exists in the list
        if (_city != null && _cities.isNotEmpty) {
          try {
            _selectedCityObj = _cities.firstWhere(
              (c) => c.name == _city,
            );
          } catch (e) {
            // City not found in list, reset to null
            _selectedCityObj = null;
            _city = null;
          }
        } else {
          _selectedCityObj = null;
        }
      });
      return;
    }

    setState(() {
      _loadingCities = true;
      _cities = [];
      _selectedCityObj = null;
    });

    try {
      final cities = await widget.locationsApi.getCitiesByGovernorate(
        governorateId,
      );
      if (mounted) {
        setState(() {
          _cities = cities;
          _loadingCities = false;
          // Try to find selected city - ensure it exists in the list
          if (_city != null && cities.isNotEmpty) {
            try {
              _selectedCityObj = cities.firstWhere(
                (c) => c.name == _city,
              );
            } catch (e) {
              // City not found in list, reset to null
              _selectedCityObj = null;
              _city = null;
            }
          } else {
            _selectedCityObj = null;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingCities = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _minRoomsController.dispose();
    _maxRoomsController.dispose();
    _minAreaController.dispose();
    _maxAreaController.dispose();
    _minBathroomsController.dispose();
    _maxBathroomsController.dispose();
    _otherCityController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final filters = <String, dynamic>{
      'governorate': _selectedGovernorateObj?.name ?? _governorate,
      'city': _selectedCityObj?.name ?? _city,
      'otherCity': _city == 'Other' ? _otherCityController.text.trim() : null,
      'minPrice': _minPriceController.text.isNotEmpty
          ? double.tryParse(_minPriceController.text)
          : null,
      'maxPrice': _maxPriceController.text.isNotEmpty
          ? double.tryParse(_maxPriceController.text)
          : null,
      'minRooms': _minRoomsController.text.isNotEmpty
          ? int.tryParse(_minRoomsController.text)
          : null,
      'maxRooms': _maxRoomsController.text.isNotEmpty
          ? int.tryParse(_maxRoomsController.text)
          : null,
      'minArea': _minAreaController.text.isNotEmpty
          ? double.tryParse(_minAreaController.text)
          : null,
      'maxArea': _maxAreaController.text.isNotEmpty
          ? double.tryParse(_maxAreaController.text)
          : null,
      'minBathrooms': _minBathroomsController.text.isNotEmpty
          ? int.tryParse(_minBathroomsController.text)
          : null,
      'maxBathrooms': _maxBathroomsController.text.isNotEmpty
          ? int.tryParse(_maxBathroomsController.text)
          : null,
    };
    // Only include non-null, non-empty values
    filters.removeWhere((key, value) => value == null || (value is String && value.isEmpty));
    widget.onApply(filters);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isArabic = localizations.locale.languageCode == 'ar';

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(localizations.filter, style: theme.textTheme.titleLarge),
                  TextButton(
                    onPressed: widget.onReset,
                    child: Text(isArabic ? 'إعادة تعيين' : 'Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Governorate
              Text(
                AppLocalizations.of(context)!.governorate,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<Governorate>(
                value: _selectedGovernorateObj,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Select governorate',
                ),
                items: [
                  const DropdownMenuItem<Governorate>(
                    value: null,
                    child: Text('All'),
                  ),
                  ...widget.governorates.map(
                    (gov) => DropdownMenuItem<Governorate>(
                      value: gov,
                      child: Text(gov.name),
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (!mounted) return;
                  setState(() {
                    // Ensure value is in items list before setting
                    if (value == null || widget.governorates.contains(value)) {
                      _selectedGovernorateObj = value;
                      _governorate = value?.name;
                      _selectedCityObj = null;
                      _city = null;
                      _cities = [];
                    } else {
                      // Value not in list, reset to null
                      _selectedGovernorateObj = null;
                      _governorate = null;
                      _selectedCityObj = null;
                      _city = null;
                      _cities = [];
                    }
                  });
                  if (value != null) {
                    _loadCities(value.id);
                  }
                },
              ),
              const SizedBox(height: 16),
              // City
              if (_selectedGovernorateObj != null) ...[
                Text(
                  AppLocalizations.of(context)!.city,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<City>(
                  value: _selectedCityObj != null && _cities.contains(_selectedCityObj)
                      ? _selectedCityObj
                      : null,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    hintText: 'Select city',
                    suffixIcon: _loadingCities
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: Padding(
                              padding: EdgeInsets.all(12.0),
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                  ),
                  items: _loadingCities
                      ? [
                          const DropdownMenuItem<City>(
                            value: null,
                            child: Text('Loading...'),
                          ),
                        ]
                      : [
                          const DropdownMenuItem<City>(
                            value: null,
                            child: Text('All'),
                          ),
                          ..._cities.map(
                            (city) => DropdownMenuItem<City>(
                              value: city,
                              child: Text(city.name),
                            ),
                          ),
                        ],
                  onChanged: _loadingCities
                      ? null
                      : (value) {
                          if (!mounted) return;
                          setState(() {
                            // Ensure value is in items list before setting
                            if (value == null || _cities.contains(value)) {
                              _selectedCityObj = value;
                              _city = value?.name;
                            } else {
                              // Value not in list, reset to null
                              _selectedCityObj = null;
                              _city = null;
                            }
                          });
                        },
                ),
                const SizedBox(height: 16),
              ],
              // Price Range
              Text(
                AppLocalizations.of(context)!.price,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minPriceController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: AppLocalizations.of(context)!.min,
                        prefixText: 'SYP ',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _maxPriceController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: AppLocalizations.of(context)!.max,
                        prefixText: 'SYP ',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Rooms
              Text(
                AppLocalizations.of(context)!.rooms,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minRoomsController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: AppLocalizations.of(context)!.min,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _maxRoomsController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: AppLocalizations.of(context)!.max,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Area
              Text(
                AppLocalizations.of(context)!.areaFilter,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minAreaController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: AppLocalizations.of(context)!.min,
                        suffixText: 'm²',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _maxAreaController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: AppLocalizations.of(context)!.max,
                        suffixText: 'm²',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Bathrooms
              Text(
                AppLocalizations.of(context)!.bathrooms,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minBathroomsController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: AppLocalizations.of(context)!.min,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _maxBathroomsController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: AppLocalizations.of(context)!.max,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _applyFilters,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(AppLocalizations.of(context)!.apply),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
