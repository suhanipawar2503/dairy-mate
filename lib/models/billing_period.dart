import 'dart:convert';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/utils/date_utils.dart';

enum BillStatus { draft, finalized }

class BillingPeriod {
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

  final List<MilkRecord> dailyRecords;
  final DateTime createdAt;
  final BillStatus status;

  BillingPeriod({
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
    this.dailyRecords = const [],
    this.status = BillStatus.draft,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get totalMilk => cowQuantity + buffaloQuantity;

  bool get isDraft => status == BillStatus.draft;

  BillingPeriod copyWith({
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
    List<MilkRecord>? dailyRecords,
    BillStatus? status,
    DateTime? createdAt,
  }) {
    return BillingPeriod(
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
      dailyRecords: dailyRecords ?? this.dailyRecords,
      status: status ?? this.status,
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
      'daily_records': jsonEncode(dailyRecords.map((r) => r.toMap()).toList()),
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory BillingPeriod.fromMap(Map<String, dynamic> map) {
    List<MilkRecord> dailyRecs = [];
    if (map['daily_records'] != null) {
      final decoded = jsonDecode(map['daily_records']) as List;
      dailyRecs = decoded.map((r) => MilkRecord.fromMap(r)).toList();
    }

    return BillingPeriod(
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
      dailyRecords: dailyRecs,
      status: BillStatus.values.byName(map['status'] ?? 'draft'),
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}
