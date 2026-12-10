import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import 'dashboard_screen.dart';
import 'distribution_screen.dart';
import 'reports_screen.dart';
import 'stations_screen.dart';
import 'widgets/person_form_dialog.dart';
import 'widgets/station_form_dialog.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedPage = 0;
  String _selectedSection = Sections.securityMorning;

  static const _titles = ['الرئيسية', 'التوزيعات', 'المحطات', 'التقارير'];

  Future<void> _addPerson() async {
    final provider = context.read<AppProvider>();
    final person = await showDialog<Person>(
      context: context,
      builder: (_) => PersonFormDialog(
        stations: provider.stations,
        section: _selectedSection,
      ),
    );
    if (person == null || !mounted) return;
    try {
      await provider.addPerson(person);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _addStation() async {
    final station = await showDialog<Station>(
      context: context,
      builder: (_) => const StationFormDialog(),
    );
    if (station == null || !mounted) return;
    try {
      await context
          .read<AppProvider>()
          .addStation(station.name, notes: station.notes);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardScreen(),
      DistributionScreen(
        selectedSection: _selectedSection,
        onSectionSelected: (section) =>
            setState(() => _selectedSection = section),
      ),
      const StationsScreen(),
      const ReportsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/eris_logo.png', width: 34, height: 34),
            const SizedBox(width: 10),
            Text(_titles[_selectedPage]),
          ],
        ),
      ),
      body: IndexedStack(index: _selectedPage, children: pages),
      floatingActionButton: _selectedPage == 1
          ? FloatingActionButton.extended(
              onPressed: _addPerson,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('إضافة فرد'),
            )
          : _selectedPage == 2
              ? FloatingActionButton.extended(
                  onPressed: _addStation,
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('إضافة محطة'),
                )
              : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedPage,
        onDestinationSelected: (index) => setState(() => _selectedPage = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'التوزيعات',
          ),
          NavigationDestination(
            icon: Icon(Icons.train_outlined),
            selectedIcon: Icon(Icons.train),
            label: 'المحطات',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'التقارير',
          ),
        ],
      ),
    );
  }
}
