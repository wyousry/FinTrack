import 'package:equatable/equatable.dart';
import 'package:fintrack/features/transactions/model/transaction_filter.dart';

class TransactionFilterState extends Equatable {
  const TransactionFilterState({required this.filter, required this.resultCount});

  final TransactionFilter filter;
  final int resultCount;

  @override
  List<Object?> get props => [filter, resultCount];
}