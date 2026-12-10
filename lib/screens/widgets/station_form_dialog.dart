import 'package:flutter/material.dart';

import '../../models/models.dart';

class StationFormDialog extends StatefulWidget {
  const StationFormDialog({this.station, super.key});

  final Station? station;

  @override
  State<StationFormDialog> createState() => _StationFormDialogState();
}

class _StationFormDialogState extends State<StationFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.station?.name ?? '');
    _notesController = TextEditingController(text: widget.station?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final station = widget.station;
    Navigator.pop(
      context,
      Station(
        id: station?.id,
        name: _nameController.text.trim(),
        sortOrder: station?.sortOrder ?? 0,
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.station != null;
    return AlertDialog(
      title: Text(isEditing ? 'تعديل المحطة' : 'إضافة محطة'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'اسم المحطة *'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'أدخل اسم المحطة' : null,
            ),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'ملاحظات المحطة'),
            ),
          ],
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
