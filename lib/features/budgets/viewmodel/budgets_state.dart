import 'package:equatable/equatable.dart';
import 'package:fintrack/features/budgets/model/budget.dart';
import 'package:fintrack/features/budgets/model/budget_summary.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';

enum BudgetsStatus { loading, success, failure }

class BudgetsState extends Equatable {
  const BudgetsState({
    required this.selectedMonth,
    required this.summary,
    this.status = BudgetsStatus.loading,
    this.budgets = const [],
    this.transactions = const [],
    this.errorMessage,
  });

  final BudgetsStatus status;
  final List<Budget> budgets;
  final List<TransactionModel> transactions;
  final DateTime selectedMonth;
  final BudgetSummary summary;
  final String? errorMessage;

  BudgetsState copyWith({
    BudgetsStatus? status,
    List<Budget>? budgets,
    List<TransactionModel>? transactions,
    DateTime? selectedMonth,
    BudgetSummary? summary,
    String? errorMessage,
  }) {
    return BudgetsState(
      status: status ?? this.status,
      budgets: budgets ?? this.budgets,
      transactions: transactions ?? this.transactions,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      summary: summary ?? this.summary,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [status, budgets, transactions, selectedMonth, summary, errorMessage];
}