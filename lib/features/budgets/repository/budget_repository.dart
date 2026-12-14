import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:fintrack/core/errors/failures.dart';
import 'package:fintrack/core/errors/firestore_errors.dart';
import 'package:fintrack/features/budgets/model/budget.dart';
import 'package:fintrack/services/firestore_service.dart';

class BudgetRepository {
  const BudgetRepository({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  final FirestoreService _firestoreService;

  Stream<List<Budget>> watchBudgets(String userId) async* {
    try {
      await for (final rows in _firestoreService.watchBudgets(userId)) {
        yield rows.map(Budget.fromMap).toList();
      }
    } on FirebaseException catch (e) {
      throw DataFailure(FirestoreErrors.messageFor(e.code));
    }
  }

  Future<void> createBudget({
    required String userId,
    required String categoryId,
    required String categoryName,
    required double amount,
    required DateTime startDate,
  }) {
    return _guard(() {
      final now = DateTime.now();
      final budget = Budget(
        id: '',
        userId: userId,
        categoryId: categoryId,
        categoryName: categoryName,
        amount: amount,
        startDate: startDate,
        createdAt: now,
        updatedAt: now,
      );
      return _firestoreService.addBudget(userId, budget.toMap());
    });
  }

  Future<void> updateAmount({
    required String userId,
    required String budgetId,
    required double amount,
  }) {
    return _guard(
      () => _firestoreService.updateBudgetAmount(userId, budgetId, amount),
    );
  }

  Future<void> deleteBudget({required String userId, required String budgetId}) {
    return _guard(() => _firestoreService.deleteBudget(userId, budgetId));
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action().timeout(
        const Duration(seconds: 8),
        onTimeout: () {},
      );
    } on FirebaseException catch (e) {
      throw DataFailure(FirestoreErrors.messageFor(e.code));
    }
  }
}