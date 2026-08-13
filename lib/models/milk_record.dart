import 'package:dairymate/utils/date_utils.dart';

class MilkRecord {
  final String id;
  final DateTime date;
  final double cowDay;
  final double cowNight;
  final double buffaloDay;
  final double buffaloNight;
  final DateTime createdAt;
  final DateTime updatedAt;

  MilkRecord({
    required this.id,
    required this.date,
    this.cowDay = 0.0,
    this.cowNight = 0.0,
    this.buffaloDay = 0.0,
    this.buffaloNight = 0.0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  double get cowTotal => cowDay + cowNight;
  double get buffaloTotal => buffaloDay + buffaloNight;
  double get totalMilk => cowTotal + buffaloTotal;

  MilkRecord copyWith({
    String? id,
    DateTime? date,
    double? cowDay,
    double? cowNight,
    double? buffaloDay,
    double? buffaloNight,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MilkRecord(
      id: id ?? this.id,
      date: date ?? this.date,
      cowDay: cowDay ?? this.cowDay,
      cowNight: cowNight ?? this.cowNight,
      buffaloDay: buffaloDay ?? this.buffaloDay,
      buffaloNight: buffaloNight ?? this.buffaloNight,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': AppDateUtils.formatDateToIso(date),
      'cow_day': cowDay,
      'cow_night': cowNight,
      'buffalo_day': buffaloDay,
      'buffalo_night': buffaloNight,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MilkRecord.fromMap(Map<String, dynamic> map) {
    return MilkRecord(
      id: map['id'],
      date: DateTime.parse(map['date']),
      cowDay: (map['cow_day'] as num).toDouble(),
      cowNight: (map['cow_night'] as num).toDouble(),
      buffaloDay: (map['buffalo_day'] as num).toDouble(),
      buffaloNight: (map['buffalo_night'] as num).toDouble(),
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}
