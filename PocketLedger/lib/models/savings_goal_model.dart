import 'package:cloud_firestore/cloud_firestore.dart';

/// Personal savings goal tracker. Does not represent an external bank account.
class SavingsGoalModel {
  const SavingsGoalModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final DateTime? targetDate;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get remaining => (targetAmount - currentAmount).clamp(0, double.infinity);
  double get ratio =>
      targetAmount <= 0 ? 0 : (currentAmount / targetAmount).clamp(0.0, 1.0);
  double get percentage => targetAmount <= 0 ? 0 : (currentAmount / targetAmount) * 100;
  bool get isCompleted => currentAmount >= targetAmount && targetAmount > 0;

  factory SavingsGoalModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return SavingsGoalModel(
      id: data['id'] as String? ?? doc.id,
      userId: data['userId'] as String? ?? '',
      name: data['name'] as String? ?? 'Savings Goal',
      targetAmount: (data['targetAmount'] as num?)?.toDouble() ?? 0,
      currentAmount: (data['currentAmount'] as num?)?.toDouble() ?? 0,
      targetDate: data['targetDate'] is Timestamp
          ? (data['targetDate'] as Timestamp).toDate()
          : null,
      note: data['note'] as String? ?? '',
      createdAt: _parseDate(data['createdAt']),
      updatedAt: _parseDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'name': name.trim(),
      'targetAmount': double.parse(targetAmount.toStringAsFixed(2)),
      'currentAmount': double.parse(currentAmount.toStringAsFixed(2)),
      'targetDate':
          targetDate != null ? Timestamp.fromDate(targetDate!) : null,
      'note': note.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  SavingsGoalModel copyWith({
    String? name,
    double? targetAmount,
    double? currentAmount,
    DateTime? targetDate,
    bool clearTargetDate = false,
    String? note,
    DateTime? updatedAt,
  }) {
    return SavingsGoalModel(
      id: id,
      userId: userId,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }
}
