import 'package:equatable/equatable.dart';
import 'package:fintrack/core/errors/failures.dart';
import 'package:fintrack/features/auth/repository/auth_repository.dart';
import 'package:fintrack/features/budgets/repository/budget_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum BudgetActionStatus { idle, saving, success, failure }

class BudgetActionsState extends Equatable {
  const BudgetActionsState({this.status = BudgetActionStatus.idle, this.errorMessage});

  final BudgetActionStatus status;
  final String? errorMessage;

  bool get isSaving => status == BudgetActionStatus.saving;

  @override
  List<Object?> get props => [status, errorMessage];
}
class BudgetActionsCubit extends Cubit<BudgetActionsState> {
  BudgetActionsCubit({
    required AuthRepository authRepository,
    required BudgetRepository budgetRepository,
  })  : _authRepository = authRepository,
        _budgetRepository = budgetRepository,
        super(const BudgetActionsState());

  final AuthRepository _authRepository;
  final BudgetRepository _budgetRepository;

  static const String _genericError = 'Something went wrong. Please try again.';

  Future<void> updateAmount({required String budgetId, required double amount}) {
    final rounded = (amount * 100).round() / 100;
    return _run((userId) => _budgetRepository.updateAmount(
          userId: userId,
          budgetId: budgetId,
          amount: rounded,
        ));
  }

  Future<void> delete(String budgetId) {
    return _run((userId) =>
        _budgetRepository.deleteBudget(userId: userId, budgetId: budgetId));
  }

  Future<void> _run(Future<void> Function(String userId) action) async {
    if (state.isSaving) return;

    final user = _authRepository.currentUser;
    if (user == null) {
      emit(const BudgetActionsState(
        status: BudgetActionStatus.failure,
        errorMessage: 'Please log in again.',
      ));
      return;
    }

    emit(const BudgetActionsState(status: BudgetActionStatus.saving));
    try {
      await action(user.uid);
      if (isClosed) return;
      emit(const BudgetActionsState(status: BudgetActionStatus.success));
    } on Failure catch (e) {
      if (isClosed) return;
      emit(BudgetActionsState(
        status: BudgetActionStatus.failure,
        errorMessage: e.message,
      ));
    } catch (e) {
      debugPrint('Budget action failed: $e');
      if (isClosed) return;
      emit(const BudgetActionsState(
        status: BudgetActionStatus.failure,
        errorMessage: _genericError,
      ));
    }
  }
}