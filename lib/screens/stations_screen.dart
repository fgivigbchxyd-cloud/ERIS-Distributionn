import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import 'widgets/station_form_dialog.dart';

class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key});

  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  String _query = '';

  Future<void> _editStation(Station station) async {
    final result = await showDialog<Station>(
      context: context,
      builder: (_) => StationFormDialog(station: station),
    );
    if (result == null || !mounted) return;
    try {
      await context.read<AppProvider>().updateStation(result);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _deleteStation(Station station) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف المحطة'),
        content: Text('هل تريد حذف محطة "${station.name}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<AppProvider>().deleteStation(station.id!);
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
    final provider = context.watch<AppProvider>();
    final stations = provider.stations.where((station) {
      final query = _query.trim().toLowerCase();
      return query.isEmpty ||
          station.name.toLowerCase().contains(query) ||
          station.notes.toLowerCase().contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'ابحث عن محطة',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${provider.stations.length} محطة',
              style: const TextStyle(
                color: Color(0xFF165D9A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Expanded(
          child: stations.isEmpty
              ? const Center(child: Text('لا توجد محطات مطابقة للبحث'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  itemCount: stations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final station = stations[index];
                    final count = provider.persons
                        .where((person) => person.stationId == station.id)
                        .length;
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE7EEF5),
                          child: Icon(Icons.train, color: Color(0xFF165D9A)),
                        ),
                        title: Text(station.name),
                        subtitle: Text(
                          station.notes.isEmpty
                              ? '$count فرد في جميع الأقسام'
                              : '${station.notes}\n$count فرد في جميع الأقسام',
                        ),
                        isThreeLine: station.notes.isNotEmpty,
                        onTap: () => _editStation(station),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') _editStation(station);
                            if (value == 'delete') _deleteStation(station);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('تعديل')),
                            PopupMenuItem(value: 'delete', child: Text('حذف')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
