import 'package:fintrack/core/errors/failures.dart';
import 'package:fintrack/core/utils/validators.dart';
import 'package:fintrack/features/auth/repository/auth_repository.dart';
import 'package:fintrack/features/budgets/model/budget_summary.dart';
import 'package:fintrack/features/budgets/repository/budget_repository.dart';
import 'package:fintrack/features/budgets/viewmodel/budget_form_state.dart';
import 'package:fintrack/features/transactions/model/category.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';
import 'package:fintrack/features/transactions/model/transaction_type.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_bloc/flutter_bloc.dart';

class BudgetFormCubit extends Cubit<BudgetFormState> {
  BudgetFormCubit({
    required AuthRepository authRepository,
    required BudgetRepository budgetRepository,
    required List<TransactionModel> transactions,
    required this.existingCategoryIds,
    DateTime? now,
  })  : _authRepository = authRepository,
        _budgetRepository = budgetRepository,
        _transactions = transactions,
        super(BudgetFormState(startDate: _monthStart(now ?? DateTime.now())));

  final AuthRepository _authRepository;
  final BudgetRepository _budgetRepository;
  final List<TransactionModel> _transactions;

  final Set<String> existingCategoryIds;

  static const String _genericError = 'Something went wrong. Please try again.';

  static DateTime _monthStart(DateTime d) => DateTime(d.year, d.month);

  double _spent(String categoryId, DateTime month) => BudgetCalculator.spentIn(
        categoryId: categoryId,
        month: month,
        transactions: _transactions,
      );

  void categorySelected(Category category) {
    if (category.type != TransactionType.expense) return;
    emit(state.copyWith(
      category: category,
      previewSpent: _spent(category.id, state.startDate),
      clearCategoryError: true,
    ));
  }

  void amountChanged(String text) {
    emit(state.copyWith(amountText: text, clearAmountError: true));
  }
  void startDateChanged(DateTime date) {
    final month = _monthStart(date);
    final category = state.category;
    emit(state.copyWith(
      startDate: month,
      previewSpent: category == null ? 0 : _spent(category.id, month),
    ));
  }

  Future<void> save() async {
    if (state.isSaving) return;

    final category = state.category;
    final amountError = state.amountText.trim().isEmpty
        ? 'Amount is required'
        : Validators.positiveAmount(state.amountText);

    String? categoryError;
    if (category == null) {
      categoryError = 'Please choose a category';
    } else if (existingCategoryIds.contains(category.id)) {
      categoryError = 'You already have a budget for this category';
    }

    if (amountError != null || categoryError != null || category == null) {
      emit(state.withErrors(amountError: amountError, categoryError: categoryError));
      return;
    }

    final user = _authRepository.currentUser;
    if (user == null) {
      emit(state.copyWith(
        status: BudgetFormStatus.failure,
        errorMessage: 'Please log in again.',
      ));
      return;
    }

    final amount = ((Validators.parseAmount(state.amountText) ?? 0) * 100).round() / 100;

    emit(state.withErrors().copyWith(status: BudgetFormStatus.saving));
    try {
      await _budgetRepository.createBudget(
        userId: user.uid,
        categoryId: category.id,
        categoryName: category.name,
        amount: amount,
        startDate: state.startDate,
      );
      if (isClosed) return;
      emit(state.copyWith(status: BudgetFormStatus.success));
    } on Failure catch (e) {
      if (isClosed) return;
      emit(state.copyWith(status: BudgetFormStatus.failure, errorMessage: e.message));
    } catch (e) {
      debugPrint('Create budget failed: $e');
      if (isClosed) return;
      emit(state.copyWith(
        status: BudgetFormStatus.failure,
        errorMessage: _genericError,
      ));
    }
  }
}