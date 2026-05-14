import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/apartment.dart';
import '../repositories/apartment_repository.dart';
import '../l10n/app_localizations.dart';

class OwnedApartmentsScreen extends StatefulWidget {
  const OwnedApartmentsScreen({super.key});

  @override
  State<OwnedApartmentsScreen> createState() => _OwnedApartmentsScreenState();
}

class _OwnedApartmentsScreenState extends State<OwnedApartmentsScreen> {
  final ApartmentRepository _repository = ApartmentRepository();
  List<Apartment> _apartments = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadApartments();
  }

  Future<void> _loadApartments() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apartments = await _repository.getMyProperties();
      if (!mounted) return;
      setState(() {
        _apartments = apartments;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.apartmentBookings),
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
                          _errorMessage!,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadApartments,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _apartments.isEmpty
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
                            'No apartments found',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _apartments.length,
                      itemBuilder: (context, index) {
                        final apartment = _apartments[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: apartment.imageUrls.isNotEmpty
                                  ? Image.network(
                                      apartment.imageUrls.first,
                                      width: 60,
                                      height: 60,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) {
                                        return Container(
                                          width: 60,
                                          height: 60,
                                          color: theme.colorScheme.surfaceVariant,
                                          child: Icon(
                                            Icons.home,
                                            color: theme.colorScheme.onSurfaceVariant,
                                          ),
                                        );
                                      },
                                    )
                                  : Container(
                                      width: 60,
                                      height: 60,
                                      color: theme.colorScheme.surfaceVariant,
                                      child: Icon(
                                        Icons.home,
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                            ),
                            title: Text(apartment.title),
                            subtitle: Text('${apartment.city}, ${apartment.governorate}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              context.push(
                                '/apartment-bookings/${apartment.id}',
                                extra: {'apartmentTitle': apartment.title},
                              );
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}

