import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../core/constants/app_constants.dart';
import '../core/constants/default_categories.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../models/user_profile.dart';

class DataSyncSnapshot<T> {
  const DataSyncSnapshot({
    required this.items,
    required this.isFromCache,
    required this.hasPendingWrites,
  });

  final T items;
  final bool isFromCache;
  final bool hasPendingWrites;
}

class FinanceRepository {
  FinanceRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection(FirestorePaths.users).doc(uid);

  CollectionReference<Map<String, dynamic>> _transactionsCol(String uid) =>
      _userDoc(uid).collection(FirestorePaths.transactions);

  CollectionReference<Map<String, dynamic>> _categoriesCol(String uid) =>
      _userDoc(uid).collection(FirestorePaths.categories);

  CollectionReference<Map<String, dynamic>> _budgetsCol(String uid) =>
      _userDoc(uid).collection(FirestorePaths.budgets);

  CollectionReference<Map<String, dynamic>> _goalsCol(String uid) =>
      _userDoc(uid).collection(FirestorePaths.savingsGoals);

  // ---------------------------------------------------------------------------
  // User profile & initial seeding
  // ---------------------------------------------------------------------------

  Stream<UserProfile?> watchUserProfile(String uid) {
    return _userDoc(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return UserProfile.fromFirestore(snap);
    });
  }

  Future<void> ensureUserInitialized({
    required String uid,
    required String email,
    required String displayName,
    String defaultCurrencyCode = AppConstants.defaultCurrencyCode,
  }) async {
    final docRef = _userDoc(uid);
    final existing = await docRef.get();
    final now = DateTime.now();

    if (!existing.exists) {
      final profile = UserProfile(
        uid: uid,
        displayName: displayName.trim().isEmpty
            ? (email.contains('@') ? email.split('@').first : 'PocketLedger User')
            : displayName.trim(),
        email: email.trim(),
        currencyCode: defaultCurrencyCode,
        themeMode: ThemeMode.system,
        notificationsEnabled: true,
        budgetWarningThreshold: 0.8,
        createdAt: now,
        updatedAt: now,
      );
      await docRef.set(profile.toFirestore(forCreate: true));
    }

    // Seed default categories only if the user has none yet.
    final catSnap = await _categoriesCol(uid).limit(1).get();
    if (catSnap.docs.isEmpty) {
      final batch = _db.batch();
      for (final category in DefaultCategories.buildForUser(uid, now)) {
        batch.set(_categoriesCol(uid).doc(category.id), category.toFirestore());
      }
      await batch.commit();
    }
  }

  Future<void> updateUserProfile(UserProfile profile) async {
    final updated = profile.copyWith(updatedAt: DateTime.now());
    await _userDoc(profile.uid).set(updated.toFirestore());
  }

  // ---------------------------------------------------------------------------
  // Transactions
  // ---------------------------------------------------------------------------

  Stream<DataSyncSnapshot<List<TransactionModel>>> watchTransactions(String uid) {
    return _transactionsCol(uid)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final list = snap.docs.map(TransactionModel.fromFirestore).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      return DataSyncSnapshot(
        items: list,
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
    });
  }

  Future<TransactionModel> createTransaction({
    required String uid,
    required String title,
    required double amount,
    required TransactionType type,
    required CategoryModel category,
    required DateTime date,
    String description = '',
    String paymentMethod = '',
  }) async {
    final doc = _transactionsCol(uid).doc();
    final now = DateTime.now();
    final tx = TransactionModel(
      id: doc.id,
      userId: uid,
      title: title.trim(),
      amount: amount,
      type: type,
      categoryId: category.id,
      categoryName: category.name,
      date: date,
      description: description.trim(),
      paymentMethod: paymentMethod.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(tx.toFirestore());
    return tx;
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    final updated = transaction.copyWith(updatedAt: DateTime.now());
    await _transactionsCol(transaction.userId)
        .doc(transaction.id)
        .set(updated.toFirestore());
  }

  Future<void> deleteTransaction({
    required String uid,
    required String transactionId,
  }) async {
    await _transactionsCol(uid).doc(transactionId).delete();
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  Stream<List<CategoryModel>> watchCategories(String uid) {
    return _categoriesCol(uid).snapshots().map((snap) {
      final list = snap.docs.map(CategoryModel.fromFirestore).toList()
        ..sort((a, b) {
          final typeCmp = a.type.index.compareTo(b.type.index);
          if (typeCmp != 0) return typeCmp;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
      return list;
    });
  }

  Future<CategoryModel> createCategory({
    required String uid,
    required String name,
    required TransactionType type,
    required String iconKey,
    required int colorValue,
  }) async {
    final doc = _categoriesCol(uid).doc();
    final now = DateTime.now();
    final category = CategoryModel(
      id: doc.id,
      userId: uid,
      name: name.trim(),
      type: type,
      iconKey: iconKey,
      colorValue: colorValue,
      isDefault: false,
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(category.toFirestore());
    return category;
  }

  Future<void> updateCategory(CategoryModel category) async {
    final updated = category.copyWith(updatedAt: DateTime.now());
    await _categoriesCol(category.userId)
        .doc(category.id)
        .set(updated.toFirestore());
  }

  Future<void> deleteCategory({
    required String uid,
    required String categoryId,
  }) async {
    await _categoriesCol(uid).doc(categoryId).delete();
  }

  // ---------------------------------------------------------------------------
  // Budgets
  // ---------------------------------------------------------------------------

  Stream<DataSyncSnapshot<List<BudgetModel>>> watchBudgets(String uid) {
    return _budgetsCol(uid)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final list = snap.docs.map(BudgetModel.fromFirestore).toList()
        ..sort((a, b) {
          final monthCmp = b.monthKey.compareTo(a.monthKey);
          if (monthCmp != 0) return monthCmp;
          return a.categoryName.toLowerCase().compareTo(
                b.categoryName.toLowerCase(),
              );
        });
      return DataSyncSnapshot(
        items: list,
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
    });
  }

  Future<BudgetModel> saveBudget({
    required String uid,
    String? existingId,
    DateTime? existingCreatedAt,
    required CategoryModel category,
    required String monthKey,
    required double limitAmount,
    required double warningThreshold,
  }) async {
    // Use deterministic ID per category + month when creating to prevent duplicates.
    final docId = existingId ?? '${monthKey}_${category.id}';
    final now = DateTime.now();
    final budget = BudgetModel(
      id: docId,
      userId: uid,
      categoryId: category.id,
      categoryName: category.name,
      monthKey: monthKey,
      limitAmount: limitAmount,
      warningThreshold: warningThreshold.clamp(0.1, 1.0),
      createdAt: existingCreatedAt ?? now,
      updatedAt: now,
    );
    await _budgetsCol(uid).doc(docId).set(budget.toFirestore());
    return budget;
  }

  Future<void> deleteBudget({
    required String uid,
    required String budgetId,
  }) async {
    await _budgetsCol(uid).doc(budgetId).delete();
  }

  // ---------------------------------------------------------------------------
  // Savings goals
  // ---------------------------------------------------------------------------

  Stream<DataSyncSnapshot<List<SavingsGoalModel>>> watchSavingsGoals(String uid) {
    return _goalsCol(uid)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final list = snap.docs.map(SavingsGoalModel.fromFirestore).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return DataSyncSnapshot(
        items: list,
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
    });
  }

  Future<SavingsGoalModel> createSavingsGoal({
    required String uid,
    required String name,
    required double targetAmount,
    double initialAmount = 0,
    DateTime? targetDate,
    String note = '',
  }) async {
    final doc = _goalsCol(uid).doc();
    final now = DateTime.now();
    final goal = SavingsGoalModel(
      id: doc.id,
      userId: uid,
      name: name.trim(),
      targetAmount: targetAmount,
      currentAmount: initialAmount.clamp(0, AppConstants.maxAmount),
      targetDate: targetDate,
      note: note.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(goal.toFirestore());
    return goal;
  }

  Future<void> updateSavingsGoal(SavingsGoalModel goal) async {
    final updated = goal.copyWith(updatedAt: DateTime.now());
    await _goalsCol(goal.userId).doc(goal.id).set(updated.toFirestore());
  }

  Future<void> adjustGoalAmount({
    required SavingsGoalModel goal,
    required double delta,
  }) async {
    final nextAmount =
        (goal.currentAmount + delta).clamp(0.0, AppConstants.maxAmount);
    await updateSavingsGoal(
      goal.copyWith(currentAmount: nextAmount, updatedAt: DateTime.now()),
    );
  }

  Future<void> deleteSavingsGoal({
    required String uid,
    required String goalId,
  }) async {
    await _goalsCol(uid).doc(goalId).delete();
  }

  // ---------------------------------------------------------------------------
  // Account data wipe (safe account deletion)
  // ---------------------------------------------------------------------------

  Future<void> deleteAllUserData(String uid) async {
    for (final col in [
      _transactionsCol(uid),
      _budgetsCol(uid),
      _categoriesCol(uid),
      _goalsCol(uid),
    ]) {
      while (true) {
        final snap = await col.limit(200).get();
        if (snap.docs.isEmpty) break;
        final batch = _db.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
    await _userDoc(uid).delete();
  }
}
