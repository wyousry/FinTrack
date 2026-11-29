import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:fintrack/features/transactions/model/category.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';
import 'package:fintrack/features/transactions/model/transaction_type.dart';

enum DatePreset { thisMonth, lastMonth, last30Days, custom }

class DateBounds extends Equatable {
  const DateBounds({this.from, this.to});

  final DateTime? from;
  final DateTime? to;

  @override
  List<Object?> get props => [from, to];
}

class TransactionFilter extends Equatable {
  const TransactionFilter({
    this.query = '',
    this.type,
    this.categoryIds = const {},
    this.datePreset,
    this.customFrom,
    this.customTo,
    this.minAmount,
    this.maxAmount,
  });

  static const TransactionFilter empty = TransactionFilter();

  final String query;
  final TransactionType? type;
  final Set<String> categoryIds;
  final DatePreset? datePreset;
  final DateTime? customFrom;
  final DateTime? customTo;
  final double? minAmount;
  final double? maxAmount;

  static const Object _unset = Object();
  TransactionFilter copyWith({
    String? query,
    Object? type = _unset,
    Set<String>? categoryIds,
    Object? datePreset = _unset,
    Object? customFrom = _unset,
    Object? customTo = _unset,
    Object? minAmount = _unset,
    Object? maxAmount = _unset,
  }) {
    return TransactionFilter(
      query: query ?? this.query,
      type: identical(type, _unset) ? this.type : type as TransactionType?,
      categoryIds: categoryIds ?? this.categoryIds,
      datePreset: identical(datePreset, _unset) ? this.datePreset : datePreset as DatePreset?,
      customFrom: identical(customFrom, _unset) ? this.customFrom : customFrom as DateTime?,
      customTo: identical(customTo, _unset) ? this.customTo : customTo as DateTime?,
      minAmount: identical(minAmount, _unset) ? this.minAmount : minAmount as double?,
      maxAmount: identical(maxAmount, _unset) ? this.maxAmount : maxAmount as double?,
    );
  }

  TransactionFilter withType(TransactionType? newType) {
    final kept = newType == null
        ? categoryIds
        : categoryIds.where((id) {
            final category = DefaultCategories.byId(id);
            return category == null || category.type == newType;
          }).toSet();
    return copyWith(type: newType, categoryIds: kept);
  }

  DateBounds? resolvedBounds(DateTime now) {
    switch (datePreset) {
      case null:
        return null;
      case DatePreset.thisMonth:
        return DateBounds(from: DateTime(now.year, now.month), to: now);
      case DatePreset.lastMonth:
        return DateBounds(
          from: DateTime(now.year, now.month - 1),
          to: DateTime(now.year, now.month, 0),
        );
      case DatePreset.last30Days:
        return DateBounds(from: DateTime(now.year, now.month, now.day - 29), to: now);
      case DatePreset.custom:
        if (customFrom == null && customTo == null) return null;
        return DateBounds(from: customFrom, to: customTo);
    }
  }
  int get advancedCount {
    var count = 0;
    if (type != null) count++;
    if (categoryIds.isNotEmpty) count++;
    if (datePreset != null) count++;
    if (minAmount != null || maxAmount != null) count++;
    return count;
  }

  int get activeCount => advancedCount + (query.trim().isNotEmpty ? 1 : 0);

  bool get isActive => activeCount > 0;

  bool matches(TransactionModel t, {DateTime? now}) {
    if (type != null && t.type != type) return false;
    if (categoryIds.isNotEmpty && !categoryIds.contains(t.categoryId)) return false;
    if (minAmount != null && t.amount < minAmount!) return false;
    if (maxAmount != null && t.amount > maxAmount!) return false;

    final bounds = resolvedBounds(now ?? DateTime.now());
    if (bounds != null) {
      final from = bounds.from;
      final to = bounds.to;
      if (from != null && t.date.isBefore(DateTime(from.year, from.month, from.day))) {
        return false;
      }
      if (to != null &&
          t.date.isAfter(DateTime(to.year, to.month, to.day, 23, 59, 59, 999))) {
        return false;
      }
    }

    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      final haystack = '${t.title} ${t.categoryName} ${t.note}'.toLowerCase();
      if (!haystack.contains(q)) return false;
    }
    return true;
  }

  List<TransactionModel> apply(List<TransactionModel> transactions, {DateTime? now}) {
    if (!isActive) return transactions;
    final current = now ?? DateTime.now();
    return transactions.where((t) => matches(t, now: current)).toList();
  }

  @override
  List<Object?> get props => [
        query,
        type,
        categoryIds,
        datePreset,
        customFrom,
        customTo,
        minAmount,
        maxAmount,
      ];
}
abstract final class AmountScale {
  static double niceCeil(double value) {
    if (value <= 0) return 100;
    final magnitude = math.pow(10, (math.log(value) / math.ln10).floor()).toDouble();
    final normalized = value / magnitude;
    final nice = normalized <= 1
        ? 1
        : normalized <= 2
            ? 2
            : normalized <= 5
                ? 5
                : 10;
    return nice * magnitude;
  }
  static List<double> histogram(List<double> amounts, double bound, {int buckets = 10}) {
    final empty = List<double>.filled(buckets, 0);
    if (bound <= 0 || amounts.isEmpty) return empty;

    final counts = List<int>.filled(buckets, 0);
    for (final amount in amounts) {
      final index = math.min(buckets - 1, math.max(0, (amount / bound * buckets).floor()));
      counts[index]++;
    }
    final maxCount = counts.fold<int>(0, (a, b) => a > b ? a : b);
    return counts.map((c) => c / maxCount).toList();
  }
}