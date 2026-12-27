import 'package:cloud_firestore/cloud_firestore.dart';

class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.categoryName,
    required this.monthKey,
    required this.limitAmount,
    required this.warningThreshold,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String categoryId;
  final String categoryName;
  final String monthKey; // Format: YYYY-MM
  final double limitAmount;
  final double warningThreshold; // 0.1..1.0
  final DateTime createdAt;
  final DateTime updatedAt;

  factory BudgetModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return BudgetModel(
      id: data['id'] as String? ?? doc.id,
      userId: data['userId'] as String? ?? '',
      categoryId: data['categoryId'] as String? ?? '',
      categoryName: data['categoryName'] as String? ?? 'Category',
      monthKey: data['monthKey'] as String? ?? '',
      limitAmount: (data['limitAmount'] as num?)?.toDouble() ?? 0,
      warningThreshold: (data['warningThreshold'] as num?)?.toDouble() ?? 0.8,
      createdAt: _parseDate(data['createdAt']),
      updatedAt: _parseDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'categoryId': categoryId.trim(),
      'categoryName': categoryName.trim(),
      'monthKey': monthKey.trim(),
      'limitAmount': double.parse(limitAmount.toStringAsFixed(2)),
      'warningThreshold': warningThreshold.clamp(0.1, 1.0),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  BudgetModel copyWith({
    String? categoryId,
    String? categoryName,
    String? monthKey,
    double? limitAmount,
    double? warningThreshold,
    DateTime? updatedAt,
  }) {
    return BudgetModel(
      id: id,
      userId: userId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      monthKey: monthKey ?? this.monthKey,
      limitAmount: limitAmount ?? this.limitAmount,
      warningThreshold: warningThreshold ?? this.warningThreshold,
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

enum BudgetStatus { healthy, approaching, exceeded }

class BudgetProgress {
  const BudgetProgress({
    required this.budget,
    required this.spent,
  });

  final BudgetModel budget;
  final double spent;

  double get remaining => budget.limitAmount - spent;
  double get ratio =>
      budget.limitAmount <= 0 ? 0 : spent / budget.limitAmount;
  double get clampedRatio => ratio.clamp(0.0, 1.0);
  double get percentage => ratio * 100;

  BudgetStatus get status {
    if (spent > budget.limitAmount) return BudgetStatus.exceeded;
    if (ratio >= budget.warningThreshold) return BudgetStatus.approaching;
    return BudgetStatus.healthy;
  }
}
