import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType {
  income,
  expense;

  String get label => this == TransactionType.income ? 'Income' : 'Expense';

  static TransactionType fromString(String? value) =>
      value == 'income' ? TransactionType.income : TransactionType.expense;
}

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.categoryName,
    required this.date,
    required this.description,
    required this.paymentMethod,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String categoryName;
  final DateTime date;
  final String description;
  final String paymentMethod;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  factory TransactionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return TransactionModel(
      id: data['id'] as String? ?? doc.id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? 'Untitled',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      type: TransactionType.fromString(data['type'] as String?),
      categoryId: data['categoryId'] as String? ?? 'exp_other',
      categoryName: data['categoryName'] as String? ?? 'Other expenses',
      date: _parseDate(data['date']),
      description: data['description'] as String? ?? '',
      paymentMethod: data['paymentMethod'] as String? ?? '',
      createdAt: _parseDate(data['createdAt']),
      updatedAt: _parseDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'title': title.trim(),
      'amount': double.parse(amount.toStringAsFixed(2)),
      'type': type.name,
      'categoryId': categoryId.trim(),
      'categoryName': categoryName.trim(),
      'date': Timestamp.fromDate(date),
      'description': description.trim(),
      'paymentMethod': paymentMethod.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  TransactionModel copyWith({
    String? title,
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? categoryName,
    DateTime? date,
    String? description,
    String? paymentMethod,
    DateTime? updatedAt,
  }) {
    return TransactionModel(
      id: id,
      userId: userId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      date: date ?? this.date,
      description: description ?? this.description,
      paymentMethod: paymentMethod ?? this.paymentMethod,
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
