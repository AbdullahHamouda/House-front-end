import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../models/apartment.dart';
import '../repositories/apartment_repository.dart';
import '../features/locations/data/locations_api.dart';
import '../features/locations/models/governorate.dart';
import '../features/locations/models/city.dart';

class AddEditPropertyScreen extends StatefulWidget {
  final String? apartmentId; // null for add, non-null for edit

  const AddEditPropertyScreen({
    super.key,
    this.apartmentId,
  });

  @override
  State<AddEditPropertyScreen> createState() => _AddEditPropertyScreenState();
}

class _AddEditPropertyScreenState extends State<AddEditPropertyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _areaController = TextEditingController();
  final _roomsController = TextEditingController();
  final _bathsController = TextEditingController();
  final _priceController = TextEditingController();
  final ApartmentRepository _repository = ApartmentRepository();
  final LocationsApi _locationsApi = LocationsApi();
  final List<String> _selectedFeatures = [];
  final List<String> _availableFeatures = [
    'wifi',
    'parking',
    'ac',
    'heating',
    'balcony',
    'garden',
    'elevator',
    'furnished',
  ];
  final ImagePicker _imagePicker = ImagePicker();
  final List<File> _selectedImages = [];
  bool _isLoading = false;
  Apartment? _existingApartment;
  
  // Location state
  List<Governorate> _governorates = [];
  List<City> _cities = [];
  Governorate? _selectedGovernorate;
  City? _selectedCity;
  bool _loadingGovernorates = false;
  bool _loadingCities = false;
  
  // Status state
  String _status = 'active'; // 'active' or 'non_active'

  @override
  void initState() {
    super.initState();
    _loadGovernorates();
    if (widget.apartmentId != null) {
      _loadApartment();
    }
  }
  
  Future<void> _loadGovernorates() async {
    setState(() {
      _loadingGovernorates = true;
    });
    try {
      final governorates = await _locationsApi.getGovernorates();
      if (mounted) {
        setState(() {
          _governorates = governorates;
          _loadingGovernorates = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingGovernorates = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading governorates: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  Future<void> _loadCities(int governorateId) async {
    setState(() {
      _loadingCities = true;
      _selectedCity = null; // Reset city when governorate changes
    });
    try {
      final cities = await _locationsApi.getCitiesByGovernorate(governorateId);
      if (mounted) {
        setState(() {
          _cities = cities;
          _loadingCities = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingCities = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading cities: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _areaController.dispose();
    _roomsController.dispose();
    _bathsController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _loadApartment() async {
    final apartment = await _repository.getApartmentById(widget.apartmentId!);
    if (mounted && apartment != null) {
      setState(() {
        _existingApartment = apartment;
        _titleController.text = apartment.title;
        _addressController.text = apartment.addressDetails ?? '';
        _areaController.text = apartment.area.toStringAsFixed(0);
        _roomsController.text = apartment.rooms.toString();
        _bathsController.text = apartment.baths.toString();
        _priceController.text = apartment.pricePerNight.toStringAsFixed(0);
        _selectedFeatures.addAll(apartment.features);
        // Note: Existing images are URLs, not Files, so we don't load them into _selectedImages
        // For edit mode, we'd need to match governorate/city by name (not implemented for now)
      });
    }
  }

  Future<void> _pickImages() async {
    if (_selectedImages.length >= 10) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Maximum 10 images allowed'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    try {
      final List<XFile> pickedFiles = await _imagePicker.pickMultiImage();
      if (pickedFiles.isNotEmpty) {
        final remainingSlots = 10 - _selectedImages.length;
        final filesToAdd = pickedFiles.take(remainingSlots).map((xFile) => File(xFile.path)).toList();
        
        setState(() {
          _selectedImages.addAll(filesToAdd);
        });

        if (pickedFiles.length > remainingSlots && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Only ${remainingSlots} image(s) added. Maximum 10 images allowed.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking images: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _saveProperty() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate required fields
    if (_selectedGovernorate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a governorate'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedCity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a city'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate images: at least 2 required (houseimage + firstroomimage)
    if (_selectedImages.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least 2 images are required: house image and first room image'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Parse numeric values
      final area = int.tryParse(_areaController.text.trim());
      final rooms = int.tryParse(_roomsController.text.trim());
      final baths = int.tryParse(_bathsController.text.trim());
      final pricePerNight = double.tryParse(_priceController.text.trim());

      if (area == null || area < 1) {
        throw Exception('Area must be a valid number >= 1');
      }
      if (rooms == null || rooms < 1) {
        throw Exception('Rooms must be a valid number >= 1');
      }
      if (baths == null || baths < 1) {
        throw Exception('Baths must be a valid number >= 1');
      }
      if (pricePerNight == null || pricePerNight <= 0) {
        throw Exception('Price per night must be a valid number > 0');
      }

      // For new apartments, call backend with multipart/form-data
      if (widget.apartmentId == null) {
        await _repository.createApartment(
          apartment: Apartment(
            id: '', // Will be set by backend
            title: _titleController.text.trim(),
            location: '${_selectedGovernorate!.name}، ${_selectedCity!.name}',
            governorate: _selectedGovernorate!.name,
            city: _selectedCity!.name,
            addressDetails: _addressController.text.trim().isEmpty
                ? null
                : _addressController.text.trim(),
            area: area.toDouble(),
            rooms: rooms,
            baths: baths,
            pricePerNight: pricePerNight,
            rating: 0.0,
            reviewCount: 0,
            imageUrl: '',
            images: [],
            features: _selectedFeatures,
            ownerId: '',
            ownerName: '',
          ),
          images: _selectedImages,
          status: _status,
          description: _descriptionController.text.trim(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Property added successfully'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        }
      } else {
        // Edit mode - update existing apartment
        await _repository.updateApartment(
          apartment: Apartment(
            id: widget.apartmentId!,
            title: _titleController.text.trim(),
            location: '${_selectedGovernorate!.name}، ${_selectedCity!.name}',
            governorate: _selectedGovernorate!.name,
            city: _selectedCity!.name,
            addressDetails: _addressController.text.trim().isEmpty
                ? null
                : _addressController.text.trim(),
            area: area.toDouble(),
            rooms: rooms,
            baths: baths,
            pricePerNight: pricePerNight,
            rating: _existingApartment?.rating ?? 0.0,
            reviewCount: _existingApartment?.reviewCount ?? 0,
            imageUrl: _existingApartment?.imageUrl ?? '',
            images: _existingApartment?.images ?? [],
            features: _selectedFeatures,
            ownerId: _existingApartment?.ownerId ?? '',
            ownerName: _existingApartment?.ownerName ?? '',
          ),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Property updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.apartmentId != null ? 'Edit Property' : 'Add Property'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    prefixIcon: Icon(Icons.title),
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 16),
                // Governorate dropdown
                DropdownButtonFormField<Governorate>(
                  value: _selectedGovernorate,
                  decoration: const InputDecoration(
                    labelText: 'Governorate',
                    prefixIcon: Icon(Icons.location_city),
                    border: OutlineInputBorder(),
                  ),
                  items: _loadingGovernorates
                      ? []
                      : [
                          const DropdownMenuItem<Governorate>(
                            value: null,
                            child: Text('Select governorate'),
                          ),
                          ..._governorates.map((gov) => DropdownMenuItem<Governorate>(
                                value: gov,
                                child: Text(gov.name),
                              )),
                        ],
                  onChanged: _loadingGovernorates
                      ? null
                      : (value) {
                          setState(() {
                            _selectedGovernorate = value;
                            _selectedCity = null; // Reset city when governorate changes
                            _cities = [];
                          });
                          if (value != null) {
                            _loadCities(value.id);
                          }
                        },
                  validator: (value) =>
                      value == null ? 'Governorate is required' : null,
                ),
                const SizedBox(height: 16),
                // City dropdown
                DropdownButtonFormField<City>(
                  value: _selectedCity,
                  decoration: InputDecoration(
                    labelText: 'City',
                    prefixIcon: const Icon(Icons.location_on),
                    border: const OutlineInputBorder(),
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
                  items: _selectedGovernorate == null
                      ? [
                          const DropdownMenuItem<City>(
                            value: null,
                            child: Text('Select governorate first'),
                          ),
                        ]
                      : [
                          const DropdownMenuItem<City>(
                            value: null,
                            child: Text('Select city'),
                          ),
                          ..._cities.map((city) => DropdownMenuItem<City>(
                                value: city,
                                child: Text(city.name),
                              )),
                        ],
                  onChanged: _selectedGovernorate == null || _loadingCities
                      ? null
                      : (value) {
                          setState(() {
                            _selectedCity = value;
                          });
                        },
                  validator: (value) =>
                      value == null ? 'City is required' : null,
                ),
                const SizedBox(height: 16),
                // Description field
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    prefixIcon: Icon(Icons.description),
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Description is required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Address Details (Optional)',
                    prefixIcon: Icon(Icons.home),
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _areaController,
                        decoration: const InputDecoration(
                          labelText: 'Area (m²)',
                          prefixIcon: Icon(Icons.square_foot),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) =>
                            value == null || value.isEmpty ? 'Area is required' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _roomsController,
                        decoration: const InputDecoration(
                          labelText: 'Rooms',
                          prefixIcon: Icon(Icons.bed),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) =>
                            value == null || value.isEmpty ? 'Rooms is required' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _bathsController,
                        decoration: const InputDecoration(
                          labelText: 'Baths',
                          prefixIcon: Icon(Icons.bathroom),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) =>
                            value == null || value.isEmpty ? 'Baths is required' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(
                    labelText: 'Price per Night (SYP)',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Price is required' : null,
                ),
                const SizedBox(height: 24),
                Text(
                  'Features',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableFeatures.map((feature) {
                    final isSelected = _selectedFeatures.contains(feature);
                    return FilterChip(
                      label: Text(feature),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedFeatures.add(feature);
                          } else {
                            _selectedFeatures.remove(feature);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                // Status control
                Text(
                  'Status',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'active',
                      label: Text('Active'),
                      icon: Icon(Icons.check_circle_outline),
                    ),
                    ButtonSegment(
                      value: 'non_active',
                      label: Text('Non-Active'),
                      icon: Icon(Icons.cancel_outlined),
                    ),
                  ],
                  selected: {_status},
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() {
                      _status = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Images',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Required: House image (1st) + First room image (2nd)\nOptional: Second room (3rd), Third room (4th), Bathroom (5th)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                if (_selectedImages.isEmpty)
                  OutlinedButton.icon(
                    onPressed: _pickImages,
                    icon: const Icon(Icons.add_photo_alternate),
                    label: const Text('Add Images (at least 2 required)'),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(_selectedImages.length, (index) {
                          // Map images to labels
                          String label;
                          if (index == 0) {
                            label = 'House';
                          } else if (index == 1) {
                            label = 'Room 1';
                          } else if (index == 2) {
                            label = 'Room 2';
                          } else if (index == 3) {
                            label = 'Room 3';
                          } else if (index == 4) {
                            label = 'Bathroom';
                          } else {
                            label = 'Image ${index + 1}';
                          }

                          return Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: index < 2
                                        ? Colors.red
                                        : Colors.grey,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.file(
                                    _selectedImages[index],
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: index < 2
                                        ? Colors.red
                                        : Colors.grey,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: CircleAvatar(
                                  radius: 12,
                                  backgroundColor: Colors.red,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    iconSize: 16,
                                    icon: const Icon(Icons.close, color: Colors.white),
                                    onPressed: () => _removeImage(index),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      if (_selectedImages.length < 5)
                        OutlinedButton.icon(
                          onPressed: _pickImages,
                          icon: const Icon(Icons.add_photo_alternate),
                          label: Text('Add More (${5 - _selectedImages.length} remaining)'),
                        ),
                    ],
                  ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveProperty,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(widget.apartmentId != null ? 'Update Property' : 'Add Property'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

