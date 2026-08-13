import 'package:dairymate/utils/date_utils.dart';

class WeeklyBill {
  final String id;
  final DateTime startDate;
  final DateTime endDate;

  final double cowDayQuantity;
  final double cowNightQuantity;
  final double cowQuantity;

  final double buffaloDayQuantity;
  final double buffaloNightQuantity;
  final double buffaloQuantity;

  final double cowRate;
  final double buffaloRate;

  final double cowAmount;
  final double buffaloAmount;
  final double totalAmount;

  final DateTime createdAt;

  WeeklyBill({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.cowDayQuantity,
    required this.cowNightQuantity,
    required this.cowQuantity,
    required this.buffaloDayQuantity,
    required this.buffaloNightQuantity,
    required this.buffaloQuantity,
    required this.cowRate,
    required this.buffaloRate,
    required this.cowAmount,
    required this.buffaloAmount,
    required this.totalAmount,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get totalMilk => cowQuantity + buffaloQuantity;

  WeeklyBill copyWith({
    String? id,
    DateTime? startDate,
    DateTime? endDate,
    double? cowDayQuantity,
    double? cowNightQuantity,
    double? cowQuantity,
    double? buffaloDayQuantity,
    double? buffaloNightQuantity,
    double? buffaloQuantity,
    double? cowRate,
    double? buffaloRate,
    double? cowAmount,
    double? buffaloAmount,
    double? totalAmount,
    DateTime? createdAt,
  }) {
    return WeeklyBill(
      id: id ?? this.id,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      cowDayQuantity: cowDayQuantity ?? this.cowDayQuantity,
      cowNightQuantity: cowNightQuantity ?? this.cowNightQuantity,
      cowQuantity: cowQuantity ?? this.cowQuantity,
      buffaloDayQuantity: buffaloDayQuantity ?? this.buffaloDayQuantity,
      buffaloNightQuantity: buffaloNightQuantity ?? this.buffaloNightQuantity,
      buffaloQuantity: buffaloQuantity ?? this.buffaloQuantity,
      cowRate: cowRate ?? this.cowRate,
      buffaloRate: buffaloRate ?? this.buffaloRate,
      cowAmount: cowAmount ?? this.cowAmount,
      buffaloAmount: buffaloAmount ?? this.buffaloAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'start_date': AppDateUtils.formatDateToIso(startDate),
      'end_date': AppDateUtils.formatDateToIso(endDate),
      'cow_day_quantity': cowDayQuantity,
      'cow_night_quantity': cowNightQuantity,
      'cow_quantity': cowQuantity,
      'buffalo_day_quantity': buffaloDayQuantity,
      'buffalo_night_quantity': buffaloNightQuantity,
      'buffalo_quantity': buffaloQuantity,
      'cow_rate': cowRate,
      'buffalo_rate': buffaloRate,
      'cow_amount': cowAmount,
      'buffalo_amount': buffaloAmount,
      'total_amount': totalAmount,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory WeeklyBill.fromMap(Map<String, dynamic> map) {
    return WeeklyBill(
      id: map['id'],
      startDate: DateTime.parse(map['start_date']),
      endDate: DateTime.parse(map['end_date']),
      cowDayQuantity: (map['cow_day_quantity'] as num).toDouble(),
      cowNightQuantity: (map['cow_night_quantity'] as num).toDouble(),
      cowQuantity: (map['cow_quantity'] as num).toDouble(),
      buffaloDayQuantity: (map['buffalo_day_quantity'] as num).toDouble(),
      buffaloNightQuantity: (map['buffalo_night_quantity'] as num).toDouble(),
      buffaloQuantity: (map['buffalo_quantity'] as num).toDouble(),
      cowRate: (map['cow_rate'] as num).toDouble(),
      buffaloRate: (map['buffalo_rate'] as num).toDouble(),
      cowAmount: (map['cow_amount'] as num).toDouble(),
      buffaloAmount: (map['buffalo_amount'] as num).toDouble(),
      totalAmount: (map['total_amount'] as num).toDouble(),
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}
