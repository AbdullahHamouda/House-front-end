import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dio/dio.dart';
import '../models/apartment.dart';
import '../repositories/apartment_repository.dart';
import '../repositories/booking_repository.dart';
import '../features/auth/data/auth_repository.dart';

class BookApartmentScreen extends StatefulWidget {
  final String apartmentId;

  const BookApartmentScreen({
    super.key,
    required this.apartmentId,
  });

  @override
  State<BookApartmentScreen> createState() => _BookApartmentScreenState();
}

class _BookApartmentScreenState extends State<BookApartmentScreen> {
  final ApartmentRepository _apartmentRepo = ApartmentRepository();
  final BookingRepository _bookingRepo = BookingRepository();
  final AuthRepository _authRepository = AuthRepository();
  final _formKey = GlobalKey<FormState>();

  Apartment? _apartment;
  DateTime? _checkIn;
  DateTime? _checkOut;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadApartment();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadApartment() async {
    final apartment = await _apartmentRepo.getApartmentById(widget.apartmentId);
    if (mounted) {
      setState(() {
        _apartment = apartment;
      });
    }
  }

  Future<void> _selectCheckIn() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      // Normalize to date-only (midnight)
      final normalizedPicked = DateTime(picked.year, picked.month, picked.day);
      
      setState(() {
        _checkIn = normalizedPicked;
        // If check-out exists and is before or equal to check-in, clear it
        if (_checkOut != null) {
          final normalizedCheckOut = DateTime(_checkOut!.year, _checkOut!.month, _checkOut!.day);
          if (normalizedCheckOut.isBefore(normalizedPicked) || normalizedCheckOut.isAtSameMomentAs(normalizedPicked)) {
            _checkOut = null;
          }
        }
      });
    }
  }

  Future<void> _selectCheckOut() async {
    if (_checkIn == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select check-in date first')),
      );
      return;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn!.add(const Duration(days: 1)),
      firstDate: _checkIn!.add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      // Normalize to date-only (midnight)
      final normalizedPicked = DateTime(picked.year, picked.month, picked.day);
      final normalizedCheckIn = DateTime(_checkIn!.year, _checkIn!.month, _checkIn!.day);
      
      // Validate: check-out must be after check-in
      if (normalizedPicked.isBefore(normalizedCheckIn) || normalizedPicked.isAtSameMomentAs(normalizedCheckIn)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Check-out date must be after check-in date'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      
      setState(() {
        _checkOut = normalizedPicked;
      });
    }
  }


  Future<void> _submitBooking() async {
    // Validate dates are selected
    if (_checkIn == null || _checkOut == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select check-in and check-out dates'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Normalize dates to date-only (midnight)
    final normalizedCheckIn = DateTime(_checkIn!.year, _checkIn!.month, _checkIn!.day);
    final normalizedCheckOut = DateTime(_checkOut!.year, _checkOut!.month, _checkOut!.day);

    // Validate end > start
    if (normalizedCheckOut.isBefore(normalizedCheckIn) || normalizedCheckOut.isAtSameMomentAs(normalizedCheckIn)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check-out date must be after check-in date'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Validate start_date >= today
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    if (normalizedCheckIn.isBefore(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check-in date must be today or later'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Call createBooking - backend returns the created booking
      await _bookingRepo.createBooking(
        apartmentId: _apartment!.id,
        apartmentTitle: _apartment!.title,
        apartmentImageUrl: _apartment!.imageUrl,
        checkIn: normalizedCheckIn,
        checkOut: normalizedCheckOut,
        pricePerNight: _apartment!.pricePerNight,
        ownerId: _apartment!.ownerId,
        ownerName: _apartment!.ownerName,
      );

      // Success - show message and navigate to My Bookings
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking created'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        // Navigate to My Bookings (current tab) and refresh
        context.go('/bookings');
      }
    } catch (e) {
      // Handle all errors including parsing errors
      if (!mounted) return;

      // Check if it's a DioException
      if (e is DioException) {
        final statusCode = e.response?.statusCode;
        final responseData = e.response?.data;

        // Handle 401/403 - force logout
        if (statusCode == 401 || statusCode == 403) {
          await _authRepository.logout();
          if (mounted) {
            context.go('/login');
          }
          return;
        }

        // Handle 400 errors
        if (statusCode == 400 && responseData is Map) {
          String errorMessage = 'Failed to create booking';

          // Check for "you owner" message
          if (responseData['Message']?.toString().toLowerCase().contains('owner') == true ||
              responseData['message']?.toString().toLowerCase().contains('owner') == true) {
            errorMessage = "You can't book your own apartment";
          }
          // Check for booking conflict message
          else if (responseData['message'] != null) {
            errorMessage = responseData['message'].toString();
          }
          // Check for validation errors
          else if (responseData['errors'] != null) {
            final errors = responseData['errors'];
            if (errors is Map && errors.isNotEmpty) {
              // Get first error value
              final firstError = errors.values.first;
              if (firstError is List && firstError.isNotEmpty) {
                errorMessage = firstError.first.toString();
              } else if (firstError is String) {
                errorMessage = firstError;
              }
            } else if (errors is List && errors.isNotEmpty) {
              errorMessage = errors.first.toString();
            }
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        } else {
          // Generic DioException error
          final errorMessage = e.response?.data['message']?.toString() ??
              e.response?.data['errors']?.toString() ??
              'Failed to create booking';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        // Handle parsing errors or other exceptions
        String errorMessage = 'Failed to create booking';
        if (e.toString().contains('Error parsing booking response')) {
          errorMessage = 'Error processing booking response. Please try again.';
        } else if (e.toString().contains('type') && e.toString().contains('subtype')) {
          errorMessage = 'Error processing booking response. Please try again.';
        } else {
          errorMessage = e.toString().replaceAll('Exception: ', '');
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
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

    if (_apartment == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Book Apartment'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final nights = _checkIn != null && _checkOut != null
        ? _checkOut!.difference(_checkIn!).inDays
        : 0;
    final totalPrice = nights * _apartment!.pricePerNight;

    return Scaffold(
      appBar: AppBar(
        title: Text(_apartment!.title),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Dates',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectCheckIn,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          _checkIn != null
                              ? DateFormat('yyyy-MM-dd').format(_checkIn!)
                              : 'Check-in',
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectCheckOut,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          _checkOut != null
                              ? DateFormat('yyyy-MM-dd').format(_checkOut!)
                              : 'Check-out',
                        ),
                      ),
                    ),
                  ],
                ),
                if (nights > 0) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Price per night',
                                style: theme.textTheme.bodyMedium,
                              ),
                              Text(
                                '${_apartment!.pricePerNight.toStringAsFixed(0)} SYP',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$nights nights',
                                style: theme.textTheme.bodyMedium,
                              ),
                              Text(
                                '${totalPrice.toStringAsFixed(0)} SYP',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${totalPrice.toStringAsFixed(0)} SYP',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitBooking,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Submit Booking Request'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
