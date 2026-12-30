import 'package:dairymate/utils/date_utils.dart';

class Payment {
  final String id;
  final String billId;
  final String userId; // Added userId for cross-user isolation
  final double amount;
  final DateTime date;
  final String notes;
  final DateTime createdAt;

  Payment({
    required this.id,
    required this.billId,
    required this.userId,
    required this.amount,
    required this.date,
    this.notes = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bill_id': billId,
      'user_id': userId,
      'amount': amount,
      'date': AppDateUtils.formatDateToIso(date),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] ?? '',
      billId: map['bill_id'] ?? '',
      userId: map['user_id'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      date: map['date'] != null ? DateTime.parse(map['date']) : DateTime.now(),
      notes: map['notes'] ?? '',
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : DateTime.now(),
    );
  }

  Payment copyWith({
    String? id,
    String? billId,
    String? userId,
    double? amount,
    DateTime? date,
    String? notes,
    DateTime? createdAt,
  }) {
    return Payment(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
