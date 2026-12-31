import 'package:dairymate/utils/date_utils.dart';

enum AnimalCategory { cow, buffalo }

enum BreedingStatus { active, calved, cancelled }

class BreedingRecord {
  final String id; // Unique ID for this specific cycle
  final String animalId; // Unique ID for the animal (shared across all its cycles)
  final String animalName;
  final AnimalCategory category;
  final DateTime breedingDate;
  final DateTime expectedCalvingDate;
  final DateTime? actualCalvingDate;
  final BreedingStatus status;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  BreedingRecord({
    required this.id,
    required this.animalId,
    required this.animalName,
    required this.category,
    required this.breedingDate,
    required this.expectedCalvingDate,
    this.actualCalvingDate,
    this.status = BreedingStatus.active,
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  BreedingRecord copyWith({
    String? id,
    String? animalId,
    String? animalName,
    AnimalCategory? category,
    DateTime? breedingDate,
    DateTime? expectedCalvingDate,
    DateTime? actualCalvingDate,
    BreedingStatus? status,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BreedingRecord(
      id: id ?? this.id,
      animalId: animalId ?? this.animalId,
      animalName: animalName ?? this.animalName,
      category: category ?? this.category,
      breedingDate: breedingDate ?? this.breedingDate,
      expectedCalvingDate: expectedCalvingDate ?? this.expectedCalvingDate,
      actualCalvingDate: actualCalvingDate ?? this.actualCalvingDate,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'animal_id': animalId,
      'animal_name': animalName,
      'category': category.name,
      'breeding_date': AppDateUtils.formatDateToIso(breedingDate),
      'expected_calving_date': AppDateUtils.formatDateToIso(expectedCalvingDate),
      'actual_calving_date': actualCalvingDate != null 
          ? AppDateUtils.formatDateToIso(actualCalvingDate!) 
          : null,
      'status': status.name,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory BreedingRecord.fromMap(Map<String, dynamic> map) {
    // Migration: If animal_id is missing, generate one from the name
    final name = map['animal_name'] ?? 'Unknown';
    final fallbackAnimalId = name.toString().trim().toLowerCase().replaceAll(' ', '_');

    return BreedingRecord(
      id: map['id'],
      animalId: map['animal_id'] ?? fallbackAnimalId,
      animalName: name,
      category: AnimalCategory.values.byName(map['category']),
      breedingDate: DateTime.parse(map['breeding_date']),
      expectedCalvingDate: DateTime.parse(map['expected_calving_date']),
      actualCalvingDate: map['actual_calving_date'] != null
          ? DateTime.parse(map['actual_calving_date'])
          : null,
      status: BreedingStatus.values.byName(map['status']),
      notes: map['notes'] ?? '',
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}
