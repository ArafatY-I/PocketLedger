import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.currencyCode,
    required this.themeMode,
    required this.notificationsEnabled,
    required this.budgetWarningThreshold,
    required this.createdAt,
    required this.updatedAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final String currencyCode;
  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final double budgetWarningThreshold;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory UserProfile.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserProfile(
      uid: data['uid'] as String? ?? doc.id,
      displayName: data['displayName'] as String? ?? 'PocketLedger User',
      email: data['email'] as String? ?? '',
      currencyCode:
          data['currencyCode'] as String? ?? AppConstants.defaultCurrencyCode,
      themeMode: _parseThemeMode(data['themeMode'] as String?),
      notificationsEnabled: data['notificationsEnabled'] as bool? ?? true,
      budgetWarningThreshold:
          (data['budgetWarningThreshold'] as num?)?.toDouble() ?? 0.8,
      createdAt: _parseDate(data['createdAt']),
      updatedAt: _parseDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore({bool forCreate = false}) {
    final safeName = displayName.trim().isEmpty
        ? 'PocketLedger User'
        : displayName.trim();
    return {
      'uid': uid,
      'displayName':
          safeName.length > 80 ? safeName.substring(0, 80) : safeName,
      'email': email.trim(),
      'currencyCode': currencyCode.toUpperCase(),
      'themeMode': themeMode.name,
      'notificationsEnabled': notificationsEnabled,
      'budgetWarningThreshold': budgetWarningThreshold.clamp(0.5, 1.0),
      'createdAt': forCreate
          ? Timestamp.fromDate(createdAt)
          : Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? currencyCode,
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    double? budgetWarningThreshold,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      currencyCode: currencyCode ?? this.currencyCode,
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      budgetWarningThreshold:
          budgetWarningThreshold ?? this.budgetWarningThreshold,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static ThemeMode _parseThemeMode(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }
}
