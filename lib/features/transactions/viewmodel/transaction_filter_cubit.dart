import 'dart:math' as math;
import 'package:fintrack/features/transactions/model/transaction_filter.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';
import 'package:fintrack/features/transactions/model/transaction_type.dart';
import 'package:fintrack/features/transactions/viewmodel/transaction_filter_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TransactionFilterCubit extends Cubit<TransactionFilterState> {
  TransactionFilterCubit({
    required List<TransactionModel> all,
    required TransactionFilter initial,
    DateTime? now,
  })  : _all = all,
        _now = now,
        amountBound = AmountScale.niceCeil(
          all.fold<double>(0, (m, t) => t.amount > m ? t.amount : m),
        ),
        super(TransactionFilterState(
          filter: initial,
          resultCount: initial.apply(all, now: now).length,
        ));

  final List<TransactionModel> _all;
  final DateTime? _now;
  final double amountBound;

  int get totalCount => _all.length;

  late final List<double> histogram = AmountScale.histogram(
    _all.map((t) => t.amount).toList(),
    amountBound,
  );

  DateTime _clock() => _now ?? DateTime.now();

  TransactionFilterState _next(TransactionFilter filter) {
    return TransactionFilterState(
      filter: filter,
      resultCount: filter.apply(_all, now: _clock()).length,
    );
  }

  void queryChanged(String query) =>
      emit(_next(state.filter.copyWith(query: query)));

  void typeChanged(TransactionType? type) =>
      emit(_next(state.filter.withType(type)));

  void toggleCategory(String id) {
    final selected = {...state.filter.categoryIds};
    if (!selected.add(id)) selected.remove(id);
    emit(_next(state.filter.copyWith(categoryIds: selected)));
  }

  void clearCategories() =>
      emit(_next(state.filter.copyWith(categoryIds: const {})));

  void presetSelected(DatePreset preset) {
    final filter = state.filter;

    if (filter.datePreset == preset) {
      emit(_next(filter.copyWith(datePreset: null, customFrom: null, customTo: null)));
      return;
    }

    if (preset == DatePreset.custom) {
      final bounds = filter.resolvedBounds(_clock());
      emit(_next(filter.copyWith(
        datePreset: DatePreset.custom,
        customFrom: bounds?.from,
        customTo: bounds?.to,
      )));
      return;
    }

    emit(_next(filter.copyWith(datePreset: preset, customFrom: null, customTo: null)));
  }

  void customFromChanged(DateTime from) => _setCustom(from: from);

  void customToChanged(DateTime to) => _setCustom(to: to);
  void _setCustom({DateTime? from, DateTime? to}) {
    final filter = state.filter;
    final bounds = filter.resolvedBounds(_clock());
    emit(_next(filter.copyWith(
      datePreset: DatePreset.custom,
      customFrom: from ?? bounds?.from,
      customTo: to ?? bounds?.to,
    )));
  }

  void minAmountChanged(double value) => _setAmount(
        min: value,
        max: math.max(state.filter.maxAmount ?? amountBound, value),
      );

  void maxAmountChanged(double value) => _setAmount(
        min: math.min(state.filter.minAmount ?? 0, value),
        max: value,
      );

  void rangeChanged(double start, double end) => _setAmount(min: start, max: end);

  void _setAmount({required double min, required double max}) {
    final lo = min.clamp(0, amountBound).toDouble().roundToDouble();
    final hi = max.clamp(0, amountBound).toDouble().roundToDouble();
    emit(_next(state.filter.copyWith(
      minAmount: lo <= 0 ? null : lo,
      maxAmount: hi >= amountBound ? null : hi,
    )));
  }

  void reset() => emit(_next(TransactionFilter.empty));
}