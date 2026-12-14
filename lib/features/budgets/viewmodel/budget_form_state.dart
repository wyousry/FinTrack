import 'package:equatable/equatable.dart';
import 'package:fintrack/features/transactions/model/category.dart';

enum BudgetFormStatus { initial, saving, success, failure }

class BudgetFormState extends Equatable {
  const BudgetFormState({
    required this.startDate,
    this.category,
    this.amountText = '',
    this.previewSpent = 0,
    this.status = BudgetFormStatus.initial,
    this.errorMessage,
    this.amountError,
    this.categoryError,
  });

  final DateTime startDate;
  final Category? category;
  final String amountText;
  final double previewSpent;
  final BudgetFormStatus status;
  final String? errorMessage;
  final String? amountError;
  final String? categoryError;

  bool get isSaving => status == BudgetFormStatus.saving;

  BudgetFormState copyWith({
    DateTime? startDate,
    Category? category,
    String? amountText,
    double? previewSpent,
    BudgetFormStatus? status,
    String? errorMessage,
    bool clearAmountError = false,
    bool clearCategoryError = false,
  }) {
    return BudgetFormState(
      startDate: startDate ?? this.startDate,
      category: category ?? this.category,
      amountText: amountText ?? this.amountText,
      previewSpent: previewSpent ?? this.previewSpent,
      status: status ?? this.status,
      errorMessage: errorMessage,
      amountError: clearAmountError ? null : amountError,
      categoryError: clearCategoryError ? null : categoryError,
    );
  }
  BudgetFormState withErrors({String? amountError, String? categoryError}) {
    return BudgetFormState(
      startDate: startDate,
      category: category,
      amountText: amountText,
      previewSpent: previewSpent,
      status: status,
      errorMessage: errorMessage,
      amountError: amountError,
      categoryError: categoryError,
    );
  }

  @override
  List<Object?> get props => [
        startDate,
        category,
        amountText,
        previewSpent,
        status,
        errorMessage,
        amountError,
        categoryError,
      ];
}