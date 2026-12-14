import 'dart:ui' as ui;
import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:fintrack/features/budgets/model/budget_summary.dart';
import 'package:fintrack/features/budgets/view/widgets/budget_bar.dart';
import 'package:flutter/material.dart';

class BudgetOverviewCard extends StatelessWidget {
  const BudgetOverviewCard({super.key, required this.summary});

  final BudgetSummary summary;

  @override
  Widget build(BuildContext context) {
    final status = summary.status;
    final isOver = status == BudgetStatus.over;
    final remaining = summary.remaining;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Positioned(
              right: -32,
              top: -32,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.1),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL MONTHLY BUDGET',
                              style: AppTextStyles.label.copyWith(letterSpacing: 0.6),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                Formatters.currency(summary.totalBudget),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.56,
                                  height: 36 / 28,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _UsageBadge(status: status, percent: summary.percent),
                    ],
                  ),
                  const SizedBox(height: 16),
                  BudgetBar(
                    fraction: summary.ratio,
                    color: budgetBarColor(status),
                    height: 12,
                    inset: 2,
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('0%', style: AppTextStyles.caption),
                        Text('Target Pace: ${summary.pacePercent}%', style: AppTextStyles.caption),
                        const Text('100%', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _StatBox(
                          leading: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppColors.negative,
                              shape: BoxShape.circle,
                            ),
                          ),
                          label: 'Spent so far',
                          value: Formatters.currency(summary.totalSpent),
                          valueColor: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatBox(
                          leading: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: (isOver ? AppColors.negative : AppColors.primary)
                                  .withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isOver ? Icons.warning_amber_rounded : Icons.check_rounded,
                              size: 12,
                              color: isOver ? AppColors.negative : AppColors.positive,
                            ),
                          ),
                          label: isOver ? 'Over budget' : 'Remaining',
                          value: isOver
                              ? '-${Formatters.currency(-remaining)}'
                              : Formatters.currency(remaining),
                          valueColor: isOver ? AppColors.negative : AppColors.positive,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(_cycleMessage(), style: AppTextStyles.caption),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _cycleMessage() {
    switch (summary.phase) {
      case CyclePhase.current:
        final days = summary.daysRemaining;
        if (days <= 0) return 'Last day of this billing cycle';
        return days == 1
            ? '1 day remaining in this billing cycle'
            : '$days days remaining in this billing cycle';
      case CyclePhase.past:
        return 'This billing cycle has ended';
      case CyclePhase.future:
        return 'This billing cycle has not started yet';
    }
  }
}

class _UsageBadge extends StatelessWidget {
  const _UsageBadge({required this.status, required this.percent});

  final BudgetStatus status;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final isOver = status == BudgetStatus.over;
    final color = isOver ? AppColors.negative : AppColors.positive;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (isOver ? AppColors.negative : AppColors.primary).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOver ? Icons.warning_amber_rounded : Icons.auto_graph_rounded,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isOver ? 'Over budget' : '$percent% Used',
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.leading,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final Widget leading;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cardTint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppTextStyles.body.copyWith(
                      fontSize: 16,
                      height: 24 / 16,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w700,
                      color: valueColor,
                    ),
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