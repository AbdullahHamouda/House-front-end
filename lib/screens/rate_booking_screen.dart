import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/booking.dart';
import '../repositories/booking_repository.dart';
import '../repositories/rating_repository.dart';

class RateBookingScreen extends StatefulWidget {
  final String bookingId;

  const RateBookingScreen({
    super.key,
    required this.bookingId,
  });

  @override
  State<RateBookingScreen> createState() => _RateBookingScreenState();
}

class _RateBookingScreenState extends State<RateBookingScreen> {
  final BookingRepository _bookingRepo = BookingRepository();
  final RatingRepository _ratingRepo = RatingRepository();
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  Booking? _booking;
  int _selectedRating = 5;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _hasRated = false;

  @override
  void initState() {
    super.initState();
    _loadBooking();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadBooking() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final bookings = await _bookingRepo.getMyBookings();
      final booking = bookings.firstWhere((b) => b.id == widget.bookingId);
      final hasRated = await _ratingRepo.hasRatedBooking(widget.bookingId);

      if (mounted) {
        setState(() {
          _booking = booking;
          _hasRated = hasRated;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submitRating() async {
    if (!_formKey.currentState!.validate()) return;
    if (_booking == null) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _ratingRepo.createRating(
        apartmentId: _booking!.apartmentId,
        rating: _selectedRating,
        comment: _commentController.text.trim().isEmpty
            ? null
            : _commentController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rating submitted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        // Pop back to bookings screen - it will refresh and hide Rate button
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        // Show backend error message
        final errorMsg = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $errorMsg'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Rate Booking'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_booking == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Rate Booking'),
        ),
        body: const Center(child: Text('Booking not found')),
      );
    }

    if (_hasRated) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Rate Booking'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'You have already rated this booking',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rate Booking'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _booking!.apartmentTitle,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Booking completed',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Rating',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final rating = index + 1;
                    return IconButton(
                      icon: Icon(
                        rating <= _selectedRating
                            ? Icons.star
                            : Icons.star_border,
                        size: 48,
                        color: rating <= _selectedRating
                            ? Colors.amber
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                        setState(() {
                          _selectedRating = rating;
                        });
                      },
                    );
                  }),
                ),
                const SizedBox(height: 24),
                Text(
                  'Comment (Optional)',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _commentController,
                  decoration: const InputDecoration(
                    hintText: 'Share your experience...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 5,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitRating,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Submit Rating'),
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

