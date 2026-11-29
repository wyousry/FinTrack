import 'dart:async';
import 'package:fintrack/core/errors/failures.dart';
import 'package:fintrack/features/auth/repository/auth_repository.dart';
import 'package:fintrack/features/transactions/model/transaction_filter.dart';
import 'package:fintrack/features/transactions/model/transaction_group.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';
import 'package:fintrack/features/transactions/model/transaction_type.dart';
import 'package:fintrack/features/transactions/repository/transaction_repository.dart';
import 'package:fintrack/features/transactions/viewmodel/transactions_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TransactionsCubit extends Cubit<TransactionsState> {
  TransactionsCubit({
    required AuthRepository authRepository,
    required TransactionRepository transactionRepository,
  })  : _authRepository = authRepository,
        _transactionRepository = transactionRepository,
        super(const TransactionsState());

  final AuthRepository _authRepository;
  final TransactionRepository _transactionRepository;
  StreamSubscription<List<TransactionModel>>? _subscription;

  static const String _genericError = 'Something went wrong. Please try again.';

  void start() {
    final user = _authRepository.currentUser;
    if (user == null) {
      emit(state.copyWith(
        status: TransactionsStatus.failure,
        errorMessage: 'Please log in to see your transactions.',
      ));
      return;
    }

    _subscription?.cancel();
    emit(state.copyWith(status: TransactionsStatus.loading));
    _subscription = _transactionRepository
        .watchTransactions(user.uid)
        .listen(_onData, onError: _onError);
  }

  void _onData(List<TransactionModel> all) {
    emit(_compute(all: all, filter: state.filter, status: TransactionsStatus.success));
  }

  void _onError(Object error, StackTrace stackTrace) {
    debugPrint('Transactions stream error: $error');
    emit(state.copyWith(
      status: TransactionsStatus.failure,
      errorMessage: error is Failure ? error.message : _genericError,
    ));
  }

  void setQuery(String query) => _applyFilter(state.filter.copyWith(query: query));

  void setType(TransactionType? type) => _applyFilter(state.filter.withType(type));

  void applyFilter(TransactionFilter filter) => _applyFilter(filter);

  void clearFilters() => _applyFilter(TransactionFilter.empty);

  void _applyFilter(TransactionFilter filter) {
    emit(_compute(all: state.all, filter: filter));
  }

  TransactionsState _compute({
    required List<TransactionModel> all,
    required TransactionFilter filter,
    TransactionsStatus? status,
  }) {
    final visible = filter.apply(all);
    return state.copyWith(
      status: status,
      all: all,
      filter: filter,
      groups: TransactionGroup.groupByDay(visible),
      visibleCount: visible.length,
    );
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}