import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/features/budgets/model/budget_summary.dart';
import 'package:flutter/material.dart';

Color budgetBarColor(BudgetStatus status) {
  switch (status) {
    case BudgetStatus.normal:
      return AppColors.primary;
    case BudgetStatus.near:
      return AppColors.textSecondary;
    case BudgetStatus.over:
      return AppColors.negative;
  }
}

class BudgetBar extends StatelessWidget {
  const BudgetBar({
    super.key,
    required this.fraction,
    required this.color,
    this.height = 8,
    this.trackColor = AppColors.lavender,
    this.inset = 0,
  });

  final double fraction;
  final Color color;
  final double height;
  final Color trackColor;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final target = fraction.clamp(0.0, 1.0).toDouble();

    return Container(
      height: height,
      padding: EdgeInsets.all(inset),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(height),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: target),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}