import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _reportKey = GlobalKey();
  bool _isExporting = false;

  Future<Uint8List> _captureReport() async {
    await WidgetsBinding.instance.endOfFrame;
    final renderObject = _reportKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('تعذر تجهيز معاينة التقرير');
    }
    final image = await renderObject.toImage(pixelRatio: 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('تعذر إنشاء صورة التقرير');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _exportPng() async {
    await _runExport(() async {
      final bytes = await _captureReport();
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/eris_distribution_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'تقرير توزيع ERIS',
      );
    });
  }

  Future<void> _printPdf() async {
    await _runExport(() async {
      final imageBytes = await _captureReport();
      final reportImage = pw.MemoryImage(imageBytes);
      final document = pw.Document();
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(16),
          build: (_) => pw.Center(
            child: pw.Image(reportImage, fit: pw.BoxFit.contain),
          ),
        ),
      );
      await Printing.layoutPdf(onLayout: (_) => document.save());
    });
  }

  Future<void> _runExport(Future<void> Function() action) async {
    setState(() => _isExporting = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إنشاء التقرير: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'تقرير التوزيع الحالي',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'معاينة وأدوات إعداد تقرير التوزيع من البيانات المحلية.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _isExporting ? null : _printPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('طباعة / حفظ PDF'),
            ),
            OutlinedButton.icon(
              onPressed: _isExporting ? null : _exportPng,
              icon: const Icon(Icons.image_outlined),
              label: const Text('مشاركة PNG'),
            ),
            if (_isExporting)
              const Padding(
                padding: EdgeInsets.all(10),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        RepaintBoundary(
          key: _reportKey,
          child: _ReportPreview(provider: provider),
        ),
      ],
    );
  }
}

class _ReportPreview extends StatelessWidget {
  const _ReportPreview({required this.provider});

  final AppProvider provider;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'ERIS Distribution',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF165D9A),
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'تقرير التوزيع على المحطات',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'إجمالي الأفراد: ${provider.totalPersonnel}    •    تاريخ التقرير: ${DateTime.now().toLocal().toString().split('.').first}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
          const Divider(height: 28),
          for (final section in Sections.all) ...[
            _SectionReport(
              section: section,
              stations: provider.stations,
              persons: provider.personsForSection(section),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _SectionReport extends StatelessWidget {
  const _SectionReport({
    required this.section,
    required this.stations,
    required this.persons,
  });

  final String section;
  final List<Station> stations;
  final List<Person> persons;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: const Color(0xFFE7EEF5),
          child: Text(
            '$section — ${persons.length} فرد',
            style: const TextStyle(
              color: Color(0xFF165D9A),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        for (final station in stations)
          _StationReport(
            station: station,
            persons: persons
                .where((person) => person.stationId == station.id)
                .toList(),
          ),
      ],
    );
  }
}

class _StationReport extends StatelessWidget {
  const _StationReport({required this.station, required this.persons});

  final Station station;
  final List<Person> persons;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${station.name} (${persons.length})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (station.notes.isNotEmpty)
            Text(station.notes,
                style: const TextStyle(color: Colors.black54, fontSize: 12)),
          for (final person in persons)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, top: 2),
              child: Text(
                '${person.name}${person.role.isEmpty ? '' : ' — ${person.role}'}${person.isSupervisor ? ' (مشرف)' : ''}',
              ),
            ),
          if (persons.isEmpty)
            const Padding(
              padding: EdgeInsetsDirectional.only(start: 12, top: 2),
              child: Text('لا يوجد أفراد', style: TextStyle(color: Colors.black45)),
            ),
          const Divider(height: 12),
        ],
      ),
    );
  }
}
