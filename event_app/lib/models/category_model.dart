import 'package:cloud_firestore/cloud_firestore.dart';

import 'transaction_model.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorValue,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final TransactionType type;
  final String iconKey;
  final int colorValue;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory CategoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return CategoryModel(
      id: data['id'] as String? ?? doc.id,
      userId: data['userId'] as String? ?? '',
      name: data['name'] as String? ?? 'Category',
      type: TransactionType.fromString(data['type'] as String?),
      iconKey: data['iconKey'] as String? ?? 'category',
      colorValue: (data['colorValue'] as num?)?.toInt() ?? 0xFF64748B,
      isDefault: data['isDefault'] as bool? ?? false,
      createdAt: _parseDate(data['createdAt']),
      updatedAt: _parseDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'name': name.trim(),
      'type': type.name,
      'iconKey': iconKey.trim(),
      'colorValue': colorValue,
      'isDefault': isDefault,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  CategoryModel copyWith({
    String? name,
    TransactionType? type,
    String? iconKey,
    int? colorValue,
    bool? isDefault,
    DateTime? updatedAt,
  }) {
    return CategoryModel(
      id: id,
      userId: userId,
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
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
