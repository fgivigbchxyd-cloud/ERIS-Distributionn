import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../data/app_database.dart';
import '../models/models.dart';

class AppProvider extends ChangeNotifier {
  AppProvider({AppDatabase? database}) : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  List<Station> _stations = const [];
  List<Person> _persons = const [];
  bool _isLoading = true;
  String? _initializationError;

  List<Station> get stations => List.unmodifiable(_stations);
  List<Person> get persons => List.unmodifiable(_persons);
  bool get isLoading => _isLoading;
  String? get initializationError => _initializationError;
  int get totalPersonnel => _persons.length;

  int personnelCountForSection(String section) =>
      _persons.where((person) => person.section == section).length;

  List<Person> personsForSection(String section) =>
      _persons.where((person) => person.section == section).toList();

  List<Person> personsAtStation(int stationId, {String? section}) =>
      _persons
          .where((person) =>
              person.stationId == stationId &&
              (section == null || person.section == section))
          .toList();

  Future<void> initialize() async {
    _isLoading = true;
    _initializationError = null;
    notifyListeners();
    try {
      await _loadData();
    } catch (error) {
      _initializationError = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await _loadData();
    _initializationError = null;
    notifyListeners();
  }

  Future<void> _loadData() async {
    final stations = await _database.getStations();
    final persons = await _database.getPersons();
    _stations = stations;
    _persons = persons;
  }

  Future<void> addPerson(Person person) async {
    _validatePerson(person);
    await _database.addPerson(person);
    await refresh();
  }

  Future<void> updatePerson(Person person) async {
    _validatePerson(person);
    await _database.updatePerson(person);
    await refresh();
  }

  Future<void> deletePerson(Person person) async {
    await _database.deletePerson(person);
    await refresh();
  }

  Future<void> movePerson(Person person, int stationId) async {
    await _database.movePerson(person, stationId);
    await refresh();
  }

  Future<void> addStation(String name, {String notes = ''}) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('اسم المحطة مطلوب');
    }
    await _database.addStation(trimmedName, notes: notes.trim());
    await refresh();
  }

  Future<void> updateStation(Station station) async {
    final trimmedName = station.name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('اسم المحطة مطلوب');
    }
    await _database.updateStation(
      Station(
        id: station.id,
        name: trimmedName,
        sortOrder: station.sortOrder,
        notes: station.notes.trim(),
      ),
    );
    await refresh();
  }

  Future<void> deleteStation(int id) async {
    await _database.deleteStation(id);
    await refresh();
  }

  void _validatePerson(Person person) {
    if (person.name.trim().isEmpty) {
      throw ArgumentError('اسم الفرد مطلوب');
    }
    if (!Sections.all.contains(person.section)) {
      throw ArgumentError('القسم المحدد غير صحيح');
    }
    if (!_stations.any((station) => station.id == person.stationId)) {
      throw ArgumentError('المحطة المحددة غير موجودة');
    }
  }
}
