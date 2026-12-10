import 'package:eris_distribution/core/constants.dart';

class Station {
  final int? id;
  final String name;
  final int sortOrder;
  final String notes;

  const Station({
    this.id,
    required this.name,
    this.sortOrder = 0,
    this.notes = '',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'sort_order': sortOrder,
        'notes': notes,
      };

  factory Station.fromMap(Map<String, Object?> map) => Station(
        id: map['id'] as int?,
        name: map['name'] as String,
        sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
        notes: (map['notes'] as String?) ?? '',
      );
}

class Person {
  final int? id;
  final String name;
  final String role;
  final int stationId;
  final String section;
  final bool isSupervisor;
  final String notes;

  const Person({
    this.id,
    required this.name,
    required this.role,
    required this.stationId,
    required this.section,
    this.isSupervisor = false,
    this.notes = '',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'role': role,
        'station_id': stationId,
        'section': section,
        'is_supervisor': isSupervisor ? 1 : 0,
        'notes': notes,
      };

  factory Person.fromMap(Map<String, Object?> map) => Person(
        id: map['id'] as int?,
        name: map['name'] as String,
        role: (map['role'] as String?) ?? '',
        stationId: map['station_id'] as int,
        section: map['section'] as String,
        isSupervisor: (map['is_supervisor'] as int?) == 1,
        notes: (map['notes'] as String?) ?? '',
      );
}
