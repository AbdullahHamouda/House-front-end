import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../models/booking.dart';
import '../repositories/booking_repository.dart';
import '../repositories/notification_repository.dart';
import '../l10n/app_localizations.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  final BookingRepository _repository = BookingRepository();
  final NotificationRepository _notificationRepo = NotificationRepository();
  late TabController _tabController;
  
  // Separate state for each tab
  List<Booking> _currentBookings = [];
  List<Booking> _pastBookings = [];
  bool _isLoadingCurrent = false;
  bool _isLoadingPast = false;
  String? _errorCurrent;
  String? _errorPast;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    // Load initial tab (Current)
    _loadCurrentBookings();
  }

  // Method to refresh bookings (can be called externally)
  void refreshBookings() {
    if (_tabController.index == 0) {
      _loadCurrentBookings();
    } else {
      _loadPastBookings();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      // Load data for the selected tab if not already loaded
      if (_tabController.index == 0 && _currentBookings.isEmpty && !_isLoadingCurrent && _errorCurrent == null) {
        _loadCurrentBookings();
      } else if (_tabController.index == 1 && _pastBookings.isEmpty && !_isLoadingPast && _errorPast == null) {
        _loadPastBookings();
      }
    }
  }

  Future<void> _loadCurrentBookings() async {
    setState(() {
      _isLoadingCurrent = true;
      _errorCurrent = null;
    });

    try {
      final bookings = await _repository.getMyBookingsNew();
      if (mounted) {
        setState(() {
          _currentBookings = bookings;
          _isLoadingCurrent = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCurrent = false;
          _errorCurrent = e.toString();
        });
      }
    }
  }

  Future<void> _loadPastBookings() async {
    setState(() {
      _isLoadingPast = true;
      _errorPast = null;
    });

    try {
      final bookings = await _repository.getMyBookingsOld();
      if (mounted) {
        setState(() {
          _pastBookings = bookings;
          _isLoadingPast = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingPast = false;
          _errorPast = e.toString();
        });
      }
    }
  }

  Future<void> _cancelBooking(Booking booking) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.cancelBooking),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppLocalizations.of(context)!.pleaseProvideReason),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.cancelReason,
                hintText: AppLocalizations.of(context)!.enterCancelReason,
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            child: Text(AppLocalizations.of(context)!.confirm),
          ),
        ],
      ),
    );

    if (confirmed == true && reasonController.text.isNotEmpty) {
      try {
        await _repository.cancelBooking(booking.id, reasonController.text);
        _notificationRepo.notifyBookingCancelled(
          booking.id,
          booking.apartmentTitle,
          reasonController.text,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking cancelled successfully'),
              backgroundColor: Colors.green,
            ),
          );
          // Reload the current tab
          if (_tabController.index == 0) {
            _loadCurrentBookings();
          } else {
            _loadPastBookings();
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
      }
    }
  }

  Future<void> _modifyBooking(Booking booking) async {
    final checkInController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(booking.checkIn),
    );
    final checkOutController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(booking.checkOut),
    );

    DateTime? newCheckIn = booking.checkIn;
    DateTime? newCheckOut = booking.checkOut;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.modifyBooking),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(AppLocalizations.of(context)!.selectNewDates),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: newCheckIn!,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      // Normalize to date-only
                      final normalized = DateTime(picked.year, picked.month, picked.day);
                      setDialogState(() {
                        newCheckIn = normalized;
                        checkInController.text = DateFormat('yyyy-MM-dd').format(normalized);
                        // If check-out is before new check-in, clear it
                        if (newCheckOut != null) {
                          final normalizedCheckOut = DateTime(newCheckOut!.year, newCheckOut!.month, newCheckOut!.day);
                          if (normalizedCheckOut.isBefore(normalized) || normalizedCheckOut.isAtSameMomentAs(normalized)) {
                            newCheckOut = null;
                            checkOutController.text = '';
                          }
                        }
                      });
                    }
                  },
                  child: Text(checkInController.text),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: newCheckOut!,
                      firstDate: newCheckIn!.add(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      // Normalize to date-only
                      final normalized = DateTime(picked.year, picked.month, picked.day);
                      final normalizedCheckIn = newCheckIn != null 
                          ? DateTime(newCheckIn!.year, newCheckIn!.month, newCheckIn!.day)
                          : null;
                      
                      // Validate check-out > check-in
                      if (normalizedCheckIn != null && 
                          (normalized.isBefore(normalizedCheckIn) || normalized.isAtSameMomentAs(normalizedCheckIn))) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Check-out date must be after check-in date'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }
                      
                      setDialogState(() {
                        newCheckOut = normalized;
                        checkOutController.text = DateFormat('yyyy-MM-dd').format(normalized);
                      });
                    }
                  },
                  child: Text(checkOutController.text),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            ElevatedButton(
              onPressed: () {
                if (newCheckIn != null && newCheckOut != null) {
                  // Validate dates before confirming
                  final normalizedCheckIn = DateTime(newCheckIn!.year, newCheckIn!.month, newCheckIn!.day);
                  final normalizedCheckOut = DateTime(newCheckOut!.year, newCheckOut!.month, newCheckOut!.day);
                  if (normalizedCheckOut.isAfter(normalizedCheckIn)) {
                    Navigator.pop(context, true);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Check-out date must be after check-in date'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                }
              },
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && newCheckIn != null && newCheckOut != null) {
      // Normalize dates and validate
      final normalizedNewCheckIn = DateTime(newCheckIn!.year, newCheckIn!.month, newCheckIn!.day);
      final normalizedNewCheckOut = DateTime(newCheckOut!.year, newCheckOut!.month, newCheckOut!.day);
      
      // Validate check-in < check-out
      if (normalizedNewCheckOut.isBefore(normalizedNewCheckIn) || 
          normalizedNewCheckOut.isAtSameMomentAs(normalizedNewCheckIn)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Check-out date must be after check-in date'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Check for conflicts (excluding current booking)
      try {
        final noConflict = await _repository.checkConflict(
          apartmentId: booking.apartmentId,
          checkIn: normalizedNewCheckIn,
          checkOut: normalizedNewCheckOut,
          excludeBookingId: booking.id,
        );

        if (!noConflict) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('These dates are not available. Please choose different dates.'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }

        // Call updateBooking - backend calculates price
        await _repository.updateBooking(
          bookingId: booking.id,
          checkIn: normalizedNewCheckIn,
          checkOut: normalizedNewCheckOut,
        );
        _notificationRepo.notifyBookingModified(booking.id, booking.apartmentTitle);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Modification requested. Waiting for owner approval.'),
              backgroundColor: Colors.green,
            ),
          );
          // Reload the current tab
          if (_tabController.index == 0) {
            _loadCurrentBookings();
          } else {
            _loadPastBookings();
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
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Navigate back or to home if no back route
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        actions: [
          // Fallback home button
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () => context.go('/'),
            tooltip: 'Home',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: AppLocalizations.of(context)!.currentBookings),
            Tab(text: AppLocalizations.of(context)!.pastBookings),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCurrentBookingsList(context),
          _buildPastBookingsList(context),
        ],
      ),
    );
  }

  Widget _buildCurrentBookingsList(BuildContext context) {
    if (_isLoadingCurrent) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorCurrent != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error: $_errorCurrent',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadCurrentBookings,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_currentBookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.noCurrentBookings,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return _buildBookingsList(context, _currentBookings);
  }

  Widget _buildPastBookingsList(BuildContext context) {
    if (_isLoadingPast) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorPast != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error: $_errorPast',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadPastBookings,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_pastBookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.noPastBookings,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return _buildBookingsList(context, _pastBookings);
  }

  Widget _buildBookingsList(BuildContext context, List<Booking> bookings) {
    final theme = Theme.of(context);

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final booking = bookings[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.image_outlined,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.apartmentTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getStatusColor(booking.status).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _getStatusColor(booking.status),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              _getStatusDisplayText(booking.status),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: _getStatusColor(booking.status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${DateFormat('yyyy-MM-dd').format(booking.checkIn)} - ${DateFormat('yyyy-MM-dd').format(booking.checkOut)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.attach_money,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${booking.totalPrice.toStringAsFixed(0)} SYP',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                // Show number of days if available
                if (booking.checkOut.difference(booking.checkIn).inDays > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.hotel,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${booking.checkOut.difference(booking.checkIn).inDays} ${booking.checkOut.difference(booking.checkIn).inDays == 1 ? AppLocalizations.of(context)!.nights : AppLocalizations.of(context)!.nightsPlural}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
                if (booking.rejectReason != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Rejected: ${booking.rejectReason}',
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                if (booking.cancelReason != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Cancelled: ${booking.cancelReason}',
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Edit button - always clickable (backend validates permissions)
                    if (booking.status.toLowerCase() != 'cancelled')
                      TextButton.icon(
                        onPressed: () {
                          debugPrint('Edit button tapped for booking ${booking.id}');
                          debugPrint('Booking dates: ${booking.checkIn} to ${booking.checkOut}');
                          debugPrint('Booking status: ${booking.status}');
                          _modifyBooking(booking);
                        },
                        icon: const Icon(Icons.edit, size: 18),
                        label: Text(AppLocalizations.of(context)!.edit),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.primary,
                        ),
                      ),
                    // Cancel button
                    if (booking.status.toLowerCase() != 'cancelled')
                      TextButton.icon(
                        onPressed: () {
                          debugPrint('Cancel button tapped for booking ${booking.id}');
                          _cancelBooking(booking);
                        },
                        icon: const Icon(Icons.cancel, size: 18),
                        label: Text(AppLocalizations.of(context)!.cancel),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                      ),
                    // Rate button - ONLY when status == 'completed'
                    if (booking.status.toLowerCase() == 'completed')
                      ElevatedButton.icon(
                        onPressed: () {
                          debugPrint('Rate button tapped for booking ${booking.id}');
                          context.push('/rate/${booking.id}');
                        },
                        icon: const Icon(Icons.star, size: 18),
                        label: Text(AppLocalizations.of(context)!.rate),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'completed':
        return Colors.grey;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  String _getStatusDisplayText(String status) {
    final localizations = AppLocalizations.of(context)!;
    switch (status.toLowerCase()) {
      case 'active':
        return localizations.active;
      case 'cancelled':
        return localizations.cancelled;
      case 'completed':
        return localizations.completed;
      default:
        return status;
    }
  }

}
