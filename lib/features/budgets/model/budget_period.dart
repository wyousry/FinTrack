enum BudgetPeriod {
  weekly,
  monthly,
  yearly;

  String get value => name;

  static BudgetPeriod fromValue(String? value) {
    return BudgetPeriod.values.firstWhere(
      (period) => period.name == value,
      orElse: () => BudgetPeriod.monthly,
    );
  }
}