import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../models/models.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final directory = await getApplicationDocumentsDirectory();
    _db = await openDatabase(join(directory.path, 'eris_distribution.db'),
        version: 1, onCreate: _createDatabase);
    return _db!;
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''CREATE TABLE stations (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE,
      sort_order INTEGER NOT NULL DEFAULT 0,
      notes TEXT NOT NULL DEFAULT ''
    )''');
    await db.execute('''CREATE TABLE persons (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT '',
      station_id INTEGER NOT NULL,
      section TEXT NOT NULL,
      is_supervisor INTEGER NOT NULL DEFAULT 0,
      notes TEXT NOT NULL DEFAULT '',
      FOREIGN KEY(station_id) REFERENCES stations(id) ON DELETE RESTRICT
    )''');
    await db.execute('CREATE UNIQUE INDEX unique_person_station ON persons(name, station_id, section)');
    await db.execute('''CREATE TABLE audit_logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      operation TEXT NOT NULL,
      details TEXT NOT NULL,
      created_at TEXT NOT NULL
    )''');
    await db.execute('''CREATE TABLE settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )''');

    await db.transaction((txn) async {
      for (var i = 0; i < InitialStations.names.length; i++) {
        await txn.insert('stations', {'name': InitialStations.names[i], 'sort_order': i});
      }
      await txn.insert('settings', {'key': 'company_name', 'value': 'شركة السكك الحديدية للخدمات المتكاملة'});
    });
  }

  Future<List<Station>> getStations() async {
    final db = await database;
    final rows = await db.query('stations', orderBy: 'sort_order ASC');
    return rows.map(Station.fromMap).toList();
  }

  Future<List<Person>> getPersons({String? section, int? stationId}) async {
    final db = await database;
    final where = <String>[];
    final args = <Object?>[];
    if (section != null) { where.add('section = ?'); args.add(section); }
    if (stationId != null) { where.add('station_id = ?'); args.add(stationId); }
    final rows = await db.query('persons',
        where: where.isEmpty ? null : where.join(' AND '),
        whereArgs: args.isEmpty ? null : args,
        orderBy: 'is_supervisor DESC, name ASC');
    return rows.map(Person.fromMap).toList();
  }

  Future<int> addPerson(Person person) async {
    final db = await database;
    final count = Sqflite.firstIntValue(await db.rawQuery(
        'SELECT COUNT(*) FROM persons WHERE name = ? AND station_id = ? AND section = ?',
        [person.name.trim(), person.stationId, person.section])) ?? 0;
    if (count > 0) throw Exception('هذا الفرد مسجل بالفعل في المحطة والقسم المحددين');
    final id = await db.insert('persons', person.toMap());
    await audit('إضافة فرد', '${person.name} — ${person.section}');
    return id;
  }

  Future<void> updatePerson(Person person) async {
    final db = await database;
    await db.update('persons', person.toMap(), where: 'id = ?', whereArgs: [person.id]);
    await audit('تعديل فرد', person.name);
  }

  Future<void> deletePerson(Person person) async {
    final db = await database;
    await db.delete('persons', where: 'id = ?', whereArgs: [person.id]);
    await audit('حذف فرد', person.name);
  }

  Future<void> movePerson(Person person, int newStationId) async {
    final db = await database;
    await db.update('persons', {'station_id': newStationId}, where: 'id = ?', whereArgs: [person.id]);
    await audit('نقل فرد', '${person.name} إلى المحطة $newStationId');
  }

  Future<void> addStation(String name, {String notes = ''}) async {
    final db = await database;
    final max = Sqflite.firstIntValue(await db.rawQuery('SELECT COALESCE(MAX(sort_order), -1) + 1 FROM stations')) ?? 0;
    await db.insert('stations', {
      'name': name.trim(),
      'sort_order': max,
      'notes': notes.trim(),
    });
    await audit('إضافة محطة', name.trim());
  }

  Future<void> updateStation(Station station) async {
    final db = await database;
    await db.update('stations', {'name': station.name, 'notes': station.notes}, where: 'id = ?', whereArgs: [station.id]);
    await audit('تعديل محطة', station.name);
  }

  Future<void> deleteStation(int id) async {
    final db = await database;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM persons WHERE station_id = ?', [id])) ?? 0;
    if (count > 0) throw Exception('لا يمكن حذف المحطة لوجود أفراد مرتبطين بها');
    await db.delete('stations', where: 'id = ?', whereArgs: [id]);
    await audit('حذف محطة', 'محطة رقم $id');
  }

  Future<void> audit(String operation, String details) async {
    final db = await database;
    await db.insert('audit_logs', {
      'operation': operation,
      'details': details,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> getAuditLogs() async {
    final db = await database;
    return db.query('audit_logs', orderBy: 'id DESC', limit: 500);
  }

  Future<String> getSetting(String key, {String defaultValue = ''}) async {
    final db = await database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return defaultValue;
    return rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>> exportDatabaseJson() async {
    final db = await database;
    return {
      'app': 'ERIS Distribution',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'stations': await db.query('stations'),
      'persons': await db.query('persons'),
      'settings': await db.query('settings'),
      'auditLogs': await db.query('audit_logs'),
    };
  }
}
