import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../models/booking_modification.dart';
import '../repositories/booking_repository.dart';

class BookingModificationsScreen extends StatefulWidget {
  const BookingModificationsScreen({super.key});

  @override
  State<BookingModificationsScreen> createState() => _BookingModificationsScreenState();
}

class _BookingModificationsScreenState extends State<BookingModificationsScreen> {
  final BookingRepository _repository = BookingRepository();
  List<BookingModification> _modifications = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadModifications();
  }

  Future<void> _loadModifications() async {
    if (!mounted) return;
    debugPrint('BookingModificationsScreen: _loadModifications START');
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('BookingModificationsScreen: Calling getBookingModifications()');
      final modifications = await _repository.getBookingModifications();
      
      if (!mounted) return;
      debugPrint('BookingModificationsScreen: Received ${modifications.length} modifications');
      
      setState(() {
        _modifications = modifications;
        _isLoading = false;
        _errorMessage = null;
      });
      debugPrint('BookingModificationsScreen: _loadModifications END - Success');
    } catch (e, stackTrace) {
      debugPrint('BookingModificationsScreen: ERROR - $e');
      debugPrint('Stack trace: $stackTrace');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        if (_errorMessage!.isEmpty) {
          _errorMessage = 'Failed to load modification requests';
        }
      });
    }
  }

  Future<void> _approveModification(BookingModification modification) async {
    debugPrint('BookingModificationsScreen: _approveModification START - id=${modification.id}');
    
    try {
      // Send modification.id (booking_change_id) as booking_id
      await _repository.approveModification(modification.id);
      
      if (!mounted) return;
      
      // Optimistic update: remove from list
      setState(() {
        _modifications.removeWhere((m) => m.id == modification.id);
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Modification approved successfully'),
          backgroundColor: Colors.green,
        ),
      );
      
      debugPrint('BookingModificationsScreen: _approveModification END - Success');
    } catch (e) {
      debugPrint('BookingModificationsScreen: _approveModification ERROR - $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceFirst('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _rejectModification(BookingModification modification) async {
    debugPrint('BookingModificationsScreen: _rejectModification START - id=${modification.id}');
    
    // Show dialog to enter reject reason
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Reject Modification'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Reason (optional)',
              hintText: 'Enter rejection reason...',
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Reject'),
            ),
          ],
        );
      },
    );

    if (reason == null) {
      // User cancelled
      return;
    }

    try {
      // Send modification.id (booking_change_id) as booking_id
      debugPrint('BookingModificationsScreen: Sending reject with booking_id=${modification.id}, reason=$reason');
      await _repository.rejectModification(modification.id, reason);
      
      if (!mounted) return;
      
      // Optimistic update: remove from list
      setState(() {
        _modifications.removeWhere((m) => m.id == modification.id);
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Modification rejected successfully'),
          backgroundColor: Colors.orange,
        ),
      );
      
      debugPrint('BookingModificationsScreen: _rejectModification END - Success');
    } catch (e) {
      debugPrint('BookingModificationsScreen: _rejectModification ERROR - $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceFirst('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildModificationCard(BookingModification modification, ThemeData theme) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.edit, size: 20, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  'Modification Request',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Booking Change ID: ${modification.id}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Original Booking ID: ${modification.bookingId}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'From: ${modification.startDate}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'To: ${modification.endDate}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total: ${modification.totalPrice.toStringAsFixed(0)} SYP',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (modification.numberOfDays > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Days: ${modification.numberOfDays}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: Text(
                    modification.status.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.orange,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => _rejectModification(modification),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                  child: const Text('Reject'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _approveModification(modification),
                  child: const Text('Approve'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Modifications'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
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
                          'Error loading modifications',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadModifications,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _modifications.isEmpty
                  ? RefreshIndicator(
                      onRefresh: _loadModifications,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 64,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No modification requests',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadModifications,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _modifications.length,
                        itemBuilder: (context, index) {
                          final modification = _modifications[index];
                          return _buildModificationCard(modification, theme);
                        },
                      ),
                    ),
    );
  }
}

