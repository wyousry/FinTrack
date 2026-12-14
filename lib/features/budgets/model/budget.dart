import 'package:equatable/equatable.dart';
import 'package:fintrack/features/budgets/model/budget_period.dart';

class Budget extends Equatable {
  const Budget({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.categoryName,
    required this.amount,
    required this.startDate,
    required this.createdAt,
    required this.updatedAt,
    this.period = BudgetPeriod.monthly,
  });

  final String id;
  final String userId;
  final String categoryId;
  final String categoryName;
  final double amount;
  final BudgetPeriod period;
  final DateTime startDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  bool isActiveIn(DateTime monthStart) {
    final start = DateTime(startDate.year, startDate.month);
    return !start.isAfter(monthStart);
  }
  factory Budget.fromMap(Map<String, dynamic> map) {
    final createdAt = map['createdAt'] as DateTime? ?? DateTime.now();
    return Budget(
      id: map['id'] as String,
      userId: map['userId'] as String? ?? '',
      categoryId: map['categoryId'] as String? ?? '',
      categoryName: map['categoryName'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      period: BudgetPeriod.fromValue(map['period'] as String?),
      startDate: map['startDate'] as DateTime? ?? createdAt,
      createdAt: createdAt,
      updatedAt: map['updatedAt'] as DateTime? ?? createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'amount': amount,
      'period': period.value,
      'startDate': startDate,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        categoryId,
        categoryName,
        amount,
        period,
        startDate,
        createdAt,
        updatedAt,
      ];
}