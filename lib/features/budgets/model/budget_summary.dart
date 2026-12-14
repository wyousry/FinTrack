import 'package:equatable/equatable.dart';
import 'package:fintrack/features/budgets/model/budget.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';

const double kBudgetNearThreshold = 0.8;
enum BudgetStatus { normal, near, over }

BudgetStatus budgetStatusFor(double ratio) {
  if (ratio > 1) return BudgetStatus.over;
  if (ratio >= kBudgetNearThreshold) return BudgetStatus.near;
  return BudgetStatus.normal;
}

class BudgetProgress extends Equatable {
  const BudgetProgress({required this.budget, required this.spent});

  final Budget budget;
  final double spent;

  double get limit => budget.amount;
  double get remaining => limit - spent;
  double get ratio => limit <= 0 ? 0 : spent / limit;
  double get barFraction => ratio.clamp(0.0, 1.0).toDouble();
  int get percent => (ratio * 100).round();
  BudgetStatus get status => budgetStatusFor(ratio);

  @override
  List<Object?> get props => [budget, spent];
}

enum CyclePhase { past, current, future }

enum BudgetInsightKind { onTrack, atRisk, overBudget }

class BudgetInsight extends Equatable {
  const BudgetInsight({required this.kind, this.amount = 0, this.count = 0});

  final BudgetInsightKind kind;
  final double amount;
  final int count;

  @override
  List<Object?> get props => [kind, amount, count];
}

class BudgetSummary extends Equatable {
  const BudgetSummary({
    required this.month,
    required this.items,
    required this.totalBudget,
    required this.totalSpent,
    required this.paceFraction,
    required this.daysRemaining,
    required this.phase,
  });

  final DateTime month;
  final List<BudgetProgress> items;
  final double totalBudget;
  final double totalSpent;
  final double paceFraction;
  final int daysRemaining;
  final CyclePhase phase;

  bool get isEmpty => items.isEmpty;
  double get remaining => totalBudget - totalSpent;
  double get ratio => totalBudget <= 0 ? 0 : totalSpent / totalBudget;
  int get percent => (ratio * 100).round();
  int get pacePercent => (paceFraction * 100).round();
  BudgetStatus get status => budgetStatusFor(ratio);

  BudgetInsight? get insight {
    if (items.isEmpty || phase != CyclePhase.current) return null;

    final overCount = items.where((i) => i.status == BudgetStatus.over).length;
    if (overCount > 0) {
      return BudgetInsight(kind: BudgetInsightKind.overBudget, count: overCount);
    }
    final projected = paceFraction > 0 ? totalSpent / paceFraction : totalSpent;
    final diff = totalBudget - projected;
    return diff >= 0
        ? BudgetInsight(kind: BudgetInsightKind.onTrack, amount: diff)
        : BudgetInsight(kind: BudgetInsightKind.atRisk, amount: -diff);
  }

  static BudgetSummary compute({
    required List<Budget> budgets,
    required List<TransactionModel> transactions,
    required DateTime month,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final monthStart = DateTime(month.year, month.month);
    final monthEnd = DateTime(month.year, month.month + 1);

    final spentByCategory = <String, double>{};
    for (final t in transactions) {
      if (!t.isExpense) continue;
      if (t.date.isBefore(monthStart) || !t.date.isBefore(monthEnd)) continue;
      spentByCategory[t.categoryId] = (spentByCategory[t.categoryId] ?? 0) + t.amount;
    }

    final items = <BudgetProgress>[
      for (final b in budgets)
        if (b.isActiveIn(monthStart))
          BudgetProgress(budget: b, spent: spentByCategory[b.categoryId] ?? 0),
    ]..sort((a, b) => b.ratio.compareTo(a.ratio));

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final currentMonthStart = DateTime(current.year, current.month);

    final CyclePhase phase;
    final double pace;
    final int daysRemaining;
    if (monthStart == currentMonthStart) {
      phase = CyclePhase.current;
      pace = current.day / daysInMonth;
      daysRemaining = daysInMonth - current.day;
    } else if (monthStart.isBefore(currentMonthStart)) {
      phase = CyclePhase.past;
      pace = 1;
      daysRemaining = 0;
    } else {
      phase = CyclePhase.future;
      pace = 0;
      daysRemaining = daysInMonth;
    }

    return BudgetSummary(
      month: monthStart,
      items: items,
      totalBudget: items.fold<double>(0, (sum, i) => sum + i.limit),
      totalSpent: items.fold<double>(0, (sum, i) => sum + i.spent),
      paceFraction: pace,
      daysRemaining: daysRemaining,
      phase: phase,
    );
  }

  @override
  List<Object?> get props => [
        month,
        items,
        totalBudget,
        totalSpent,
        paceFraction,
        daysRemaining,
        phase,
      ];
}

abstract final class BudgetCalculator {
  static double spentIn({
    required String categoryId,
    required DateTime month,
    required List<TransactionModel> transactions,
  }) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    var total = 0.0;
    for (final t in transactions) {
      if (t.isExpense &&
          t.categoryId == categoryId &&
          !t.date.isBefore(start) &&
          t.date.isBefore(end)) {
        total += t.amount;
      }
    }
    return total;
  }
}