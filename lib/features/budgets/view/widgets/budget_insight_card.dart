import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:fintrack/features/budgets/model/budget_summary.dart';
import 'package:flutter/material.dart';

class BudgetInsightCard extends StatelessWidget {
  const BudgetInsightCard({super.key, required this.insight});

  final BudgetInsight insight;

  @override
  Widget build(BuildContext context) {
    final isWarning = insight.kind != BudgetInsightKind.onTrack;

    final (title, message) = switch (insight.kind) {
      BudgetInsightKind.onTrack => (
          'Great pacing this month!',
          'You are spending slower than planned. At this rate you will finish about '
              '${Formatters.currencyShort(insight.amount)} under budget by month-end.',
        ),
      BudgetInsightKind.atRisk => (
          'Spending is ahead of plan',
          'At this rate you may go about ${Formatters.currencyShort(insight.amount)} '
              'over budget by month-end.',
        ),
      BudgetInsightKind.overBudget => (
          insight.count == 1
              ? '1 category is over budget'
              : '${insight.count} categories are over budget',
          'Review those limits or slow down your spending to get back on track.',
        ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isWarning ? AppColors.expenseTint : AppColors.mintBright,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isWarning ? Icons.warning_amber_rounded : Icons.lightbulb_outline_rounded,
              size: 16,
              color: isWarning ? AppColors.negative : AppColors.positive,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: AppTextStyles.caption.copyWith(
                    height: 17.88 / 11,
                    color: const Color(0xFF3C4A42),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}