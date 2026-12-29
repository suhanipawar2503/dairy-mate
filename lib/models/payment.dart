import 'package:dairymate/utils/date_utils.dart';

class Payment {
  final String id;
  final String billId;
  final double amount;
  final DateTime date;
  final String notes;
  final DateTime createdAt;

  Payment({
    required this.id,
    required this.billId,
    required this.amount,
    required this.date,
    this.notes = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bill_id': billId,
      'amount': amount,
      'date': AppDateUtils.formatDateToIso(date),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'],
      billId: map['bill_id'],
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date']),
      notes: map['notes'] ?? '',
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Payment copyWith({
    String? id,
    String? billId,
    double? amount,
    DateTime? date,
    String? notes,
    DateTime? createdAt,
  }) {
    return Payment(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
