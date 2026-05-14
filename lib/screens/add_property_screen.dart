import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../l10n/app_localizations.dart';

class AddPropertyScreen extends StatelessWidget {
  const AddPropertyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.addProperty),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.add_home_work),
                title: const Text('Add New Property'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  context.push('/add-edit-property');
                },
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.home),
                title: const Text('My Properties'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  context.push('/my-properties');
                },
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.inbox),
                title: const Text('Booking Requests'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  context.push('/owner-requests');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

