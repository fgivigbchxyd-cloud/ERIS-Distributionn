import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import 'widgets/person_form_dialog.dart';

class DistributionScreen extends StatefulWidget {
  const DistributionScreen({
    required this.selectedSection,
    required this.onSectionSelected,
    super.key,
  });

  final String selectedSection;
  final ValueChanged<String> onSectionSelected;

  @override
  State<DistributionScreen> createState() => _DistributionScreenState();
}

class _DistributionScreenState extends State<DistributionScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _editPerson(Person person) async {
    final provider = context.read<AppProvider>();
    final edited = await showDialog<Person>(
      context: context,
      builder: (_) => PersonFormDialog(
        stations: provider.stations,
        section: person.section,
        person: person,
      ),
    );
    if (edited == null || !mounted) return;
    try {
      await provider.updatePerson(edited);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _movePerson(Person person) async {
    final provider = context.read<AppProvider>();
    var stationId = person.stationId;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('نقل الفرد إلى محطة'),
        content: StatefulBuilder(
          builder: (context, setDialogState) => DropdownButtonFormField<int>(
            value: stationId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'المحطة الجديدة'),
            items: provider.stations
                .map((station) => DropdownMenuItem(
                      value: station.id,
                      child: Text(station.name),
                    ))
                .toList(),
            onChanged: (value) {
              if (value != null) setDialogState(() => stationId = value);
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('نقل'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || stationId == person.stationId) return;
    try {
      await provider.movePerson(person, stationId);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _deletePerson(Person person) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف الفرد'),
        content: Text('هل تريد حذف "${person.name}" من التوزيع؟'),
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
      await context.read<AppProvider>().deletePerson(person);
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
    final sectionPersons = provider.personsForSection(widget.selectedSection);
    final query = _query.trim().toLowerCase();
    final stations = provider.stations.where((station) {
      if (query.isEmpty) return true;
      if (station.name.toLowerCase().contains(query) ||
          station.notes.toLowerCase().contains(query)) {
        return true;
      }
      return sectionPersons.any((person) =>
          person.stationId == station.id &&
          (person.name.toLowerCase().contains(query) ||
              person.role.toLowerCase().contains(query) ||
              person.notes.toLowerCase().contains(query)));
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final section in Sections.all)
                    ChoiceChip(
                      label: Text(section),
                      selected: widget.selectedSection == section,
                      onSelected: (_) => widget.onSectionSelected(section),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'ابحث عن محطة أو فرد',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close),
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${sectionPersons.length} فرد في ${widget.selectedSection}',
                  style: const TextStyle(
                    color: Color(0xFF165D9A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: stations.isEmpty
              ? const Center(child: Text('لا توجد محطات مطابقة للبحث'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: stations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final station = stations[index];
                    final people = sectionPersons
                        .where((person) => person.stationId == station.id)
                        .toList();
                    return _StationDistributionTile(
                      station: station,
                      people: people,
                      onEdit: _editPerson,
                      onMove: _movePerson,
                      onDelete: _deletePerson,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _StationDistributionTile extends StatelessWidget {
  const _StationDistributionTile({
    required this.station,
    required this.people,
    required this.onEdit,
    required this.onMove,
    required this.onDelete,
  });

  final Station station;
  final List<Person> people;
  final ValueChanged<Person> onEdit;
  final ValueChanged<Person> onMove;
  final ValueChanged<Person> onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey('station-${station.id}'),
        title: Text(station.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: station.notes.isEmpty
            ? null
            : Text(
                station.notes,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFE7EEF5),
          child: Icon(Icons.train, color: Color(0xFF165D9A)),
        ),
        trailing: Chip(
          label: Text('${people.length}'),
          visualDensity: VisualDensity.compact,
        ),
        children: [
          if (people.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                'لا يوجد أفراد مسجلون في هذا القسم',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          for (final person in people)
            _PersonTile(
              person: person,
              onEdit: () => onEdit(person),
              onMove: () => onMove(person),
              onDelete: () => onDelete(person),
            ),
        ],
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.person,
    required this.onEdit,
    required this.onMove,
    required this.onDelete,
  });

  final Person person;
  final VoidCallback onEdit;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (person.role.isNotEmpty) person.role,
      if (person.isSupervisor) 'مشرف',
    ].join(' • ');
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: person.isSupervisor
            ? const Color(0xFFFFF1D6)
            : const Color(0xFFE7EEF5),
        child: Icon(
          person.isSupervisor ? Icons.star : Icons.person_outline,
          color: person.isSupervisor
              ? const Color(0xFFB77900)
              : const Color(0xFF165D9A),
        ),
      ),
      title: Text(person.name),
      subtitle: Text(subtitle.isEmpty ? '—' : subtitle),
      trailing: PopupMenuButton<String>(
        tooltip: 'خيارات الفرد',
        onSelected: (value) {
          switch (value) {
            case 'edit':
              onEdit();
              break;
            case 'move':
              onMove();
              break;
            case 'delete':
              onDelete();
              break;
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'edit', child: Text('تعديل البيانات')),
          PopupMenuItem(value: 'move', child: Text('نقل إلى محطة')),
          PopupMenuItem(value: 'delete', child: Text('حذف')),
        ],
      ),
    );
  }
}
