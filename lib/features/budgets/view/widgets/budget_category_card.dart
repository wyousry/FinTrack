import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:fintrack/core/widgets/app_card.dart';
import 'package:fintrack/features/budgets/model/budget_summary.dart';
import 'package:fintrack/features/budgets/view/widgets/budget_bar.dart';
import 'package:fintrack/features/transactions/view/category_style.dart';
import 'package:flutter/material.dart';

class BudgetCategoryCard extends StatelessWidget {
  const BudgetCategoryCard({super.key, required this.progress, required this.onTap});

  final BudgetProgress progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final style = CategoryStyle.of(p.budget.categoryId);
    final status = p.status;

    final String leftText;
    final Color leftColor;
    switch (status) {
      case BudgetStatus.normal:
        leftText = '${Formatters.currencyShort(p.remaining)} left';
        leftColor = AppColors.positive;
      case BudgetStatus.near:
        leftText = '${Formatters.currencyShort(p.remaining)} left';
        leftColor = AppColors.textPrimary;
      case BudgetStatus.over:
        leftText = '${Formatters.currencyShort(-p.remaining)} over';
        leftColor = AppColors.negative;
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      radius: 12,
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: style.tint, shape: BoxShape.circle),
                child: Icon(style.icon, size: 20, color: style.iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.budget.categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body,
                          ),
                        ),
                        if (status == BudgetStatus.near) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.negative,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                        if (status == BudgetStatus.over) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 14,
                            color: AppColors.negative,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${Formatters.currency(p.spent)} of ${Formatters.currency(p.limit)} limit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    leftText,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: leftColor,
                    ),
                  ),
                  Text('${p.percent}%', style: AppTextStyles.caption),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          BudgetBar(
            fraction: p.barFraction,
            color: budgetBarColor(status),
            height: 8,
          ),
        ],
      ),
    );
  }
}