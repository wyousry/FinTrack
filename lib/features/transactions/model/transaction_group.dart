import 'package:equatable/equatable.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';

class TransactionGroup extends Equatable {
  const TransactionGroup({required this.day, required this.transactions});

  final DateTime day;
  final List<TransactionModel> transactions;

  static List<TransactionGroup> groupByDay(List<TransactionModel> transactions) {
    final groups = <TransactionGroup>[];
    DateTime? currentDay;
    var bucket = <TransactionModel>[];

    for (final t in transactions) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      if (currentDay == null || day != currentDay) {
        if (currentDay != null) {
          groups.add(TransactionGroup(day: currentDay, transactions: bucket));
        }
        currentDay = day;
        bucket = [t];
      } else {
        bucket.add(t);
      }
    }
    if (currentDay != null) {
      groups.add(TransactionGroup(day: currentDay, transactions: bucket));
    }
    return groups;
  }

  @override
  List<Object?> get props => [day, transactions];
}