import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../models/models.dart';

class PersonFormDialog extends StatefulWidget {
  const PersonFormDialog({
    required this.stations,
    required this.section,
    this.person,
    super.key,
  });

  final List<Station> stations;
  final String section;
  final Person? person;

  @override
  State<PersonFormDialog> createState() => _PersonFormDialogState();
}

class _PersonFormDialogState extends State<PersonFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _roleController;
  late final TextEditingController _notesController;
  late int? _stationId;
  late bool _isSupervisor;

  @override
  void initState() {
    super.initState();
    final person = widget.person;
    _nameController = TextEditingController(text: person?.name ?? '');
    _roleController = TextEditingController(text: person?.role ?? '');
    _notesController = TextEditingController(text: person?.notes ?? '');
    _stationId = widget.stations.any((station) => station.id == person?.stationId)
        ? person?.stationId
        : widget.stations.isEmpty
            ? null
            : widget.stations.first.id;
    _isSupervisor = person?.isSupervisor ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate() || _stationId == null) return;
    final original = widget.person;
    Navigator.of(context).pop(
      Person(
        id: original?.id,
        name: _nameController.text.trim(),
        role: _roleController.text.trim(),
        stationId: _stationId!,
        section: original?.section ?? widget.section,
        isSupervisor: _isSupervisor,
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.person == null ? 'إضافة فرد' : 'تعديل بيانات الفرد'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'اسم الفرد *'),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'أدخل الاسم' : null,
              ),
              TextFormField(
                controller: _roleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'المسمى الوظيفي'),
              ),
              DropdownButtonFormField<int>(
                value: _stationId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'المحطة'),
                items: widget.stations
                    .map((station) => DropdownMenuItem(
                          value: station.id,
                          child: Text(station.name),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _stationId = value),
                validator: (value) => value == null ? 'أضف محطة أولاً' : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تعيين كمشرف'),
                  value: _isSupervisor,
                  onChanged: (value) =>
                      setState(() => _isSupervisor = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'ملاحظات'),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'القسم: ${Sections.all.contains(widget.section) ? widget.section : 'غير محدد'}',
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _submit, child: const Text('حفظ')),
      ],
    );
  }
}
