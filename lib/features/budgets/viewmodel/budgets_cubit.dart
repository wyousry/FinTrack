import 'dart:async';
import 'package:fintrack/core/errors/failures.dart';
import 'package:fintrack/features/auth/repository/auth_repository.dart';
import 'package:fintrack/features/budgets/model/budget.dart';
import 'package:fintrack/features/budgets/model/budget_summary.dart';
import 'package:fintrack/features/budgets/repository/budget_repository.dart';
import 'package:fintrack/features/budgets/viewmodel/budgets_state.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';
import 'package:fintrack/features/transactions/repository/transaction_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BudgetsCubit extends Cubit<BudgetsState> {
  BudgetsCubit({
    required AuthRepository authRepository,
    required BudgetRepository budgetRepository,
    required TransactionRepository transactionRepository,
  })  : _authRepository = authRepository,
        _budgetRepository = budgetRepository,
        _transactionRepository = transactionRepository,
        super(_initialState());

  final AuthRepository _authRepository;
  final BudgetRepository _budgetRepository;
  final TransactionRepository _transactionRepository;

  StreamSubscription<List<Budget>>? _budgetsSubscription;
  StreamSubscription<List<TransactionModel>>? _transactionsSubscription;
  bool _budgetsLoaded = false;
  bool _transactionsLoaded = false;

  static const String _genericError = 'Something went wrong. Please try again.';

  static BudgetsState _initialState() {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);
    return BudgetsState(
      selectedMonth: month,
      summary: BudgetSummary.compute(
        budgets: const [],
        transactions: const [],
        month: month,
      ),
    );
  }
  late final List<DateTime> monthOptions = List.generate(12, (i) {
    final now = DateTime.now();
    return DateTime(now.year, now.month - i);
  });

  void start() {
    final user = _authRepository.currentUser;
    if (user == null) {
      emit(state.copyWith(
        status: BudgetsStatus.failure,
        errorMessage: 'Please log in to see your budgets.',
      ));
      return;
    }

    _budgetsSubscription?.cancel();
    _transactionsSubscription?.cancel();
    _budgetsLoaded = false;
    _transactionsLoaded = false;
    emit(state.copyWith(status: BudgetsStatus.loading));

    _budgetsSubscription = _budgetRepository
        .watchBudgets(user.uid)
        .listen(_onBudgets, onError: _onError);
    _transactionsSubscription = _transactionRepository
        .watchTransactions(user.uid)
        .listen(_onTransactions, onError: _onError);
  }

  void _onBudgets(List<Budget> budgets) {
    _budgetsLoaded = true;
    _refresh(budgets: budgets);
  }

  void _onTransactions(List<TransactionModel> transactions) {
    _transactionsLoaded = true;
    _refresh(transactions: transactions);
  }

  void _refresh({List<Budget>? budgets, List<TransactionModel>? transactions}) {
    final nextBudgets = budgets ?? state.budgets;
    final nextTransactions = transactions ?? state.transactions;

    emit(state.copyWith(
      status: (_budgetsLoaded && _transactionsLoaded) ? BudgetsStatus.success : null,
      budgets: nextBudgets,
      transactions: nextTransactions,
      summary: BudgetSummary.compute(
        budgets: nextBudgets,
        transactions: nextTransactions,
        month: state.selectedMonth,
      ),
    ));
  }

  void _onError(Object error, StackTrace stackTrace) {
    debugPrint('Budgets stream error: $error');
    emit(state.copyWith(
      status: BudgetsStatus.failure,
      errorMessage: error is Failure ? error.message : _genericError,
    ));
  }

  void selectMonth(DateTime month) {
    emit(state.copyWith(
      selectedMonth: month,
      summary: BudgetSummary.compute(
        budgets: state.budgets,
        transactions: state.transactions,
        month: month,
      ),
    ));
  }

  @override
  Future<void> close() {
    _budgetsSubscription?.cancel();
    _transactionsSubscription?.cancel();
    return super.close();
  }
}