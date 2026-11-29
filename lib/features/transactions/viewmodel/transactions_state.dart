import 'package:equatable/equatable.dart';
import 'package:fintrack/features/transactions/model/transaction_filter.dart';
import 'package:fintrack/features/transactions/model/transaction_group.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';

enum TransactionsStatus { loading, success, failure }

class TransactionsState extends Equatable {
  const TransactionsState({
    this.status = TransactionsStatus.loading,
    this.all = const [],
    this.filter = TransactionFilter.empty,
    this.groups = const [],
    this.visibleCount = 0,
    this.errorMessage,
  });

  final TransactionsStatus status;
  final List<TransactionModel> all;
  final TransactionFilter filter;
  final List<TransactionGroup> groups;
  final int visibleCount;
  final String? errorMessage;

  bool get hasAny => all.isNotEmpty;

  TransactionsState copyWith({
    TransactionsStatus? status,
    List<TransactionModel>? all,
    TransactionFilter? filter,
    List<TransactionGroup>? groups,
    int? visibleCount,
    String? errorMessage,
  }) {
    return TransactionsState(
      status: status ?? this.status,
      all: all ?? this.all,
      filter: filter ?? this.filter,
      groups: groups ?? this.groups,
      visibleCount: visibleCount ?? this.visibleCount,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, all, filter, groups, visibleCount, errorMessage];
}