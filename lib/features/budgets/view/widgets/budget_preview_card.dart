import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:fintrack/features/budgets/view/widgets/budget_bar.dart';
import 'package:flutter/material.dart';

class BudgetPreviewCard extends StatelessWidget {
  const BudgetPreviewCard({
    super.key,
    required this.categoryName,
    required this.limit,
    required this.spent,
    required this.startDate,
  });

  final String? categoryName;
  final double limit;
  final double spent;
  final DateTime startDate;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final startMonth = DateTime(startDate.year, startDate.month);
    final isActive = !startMonth.isAfter(DateTime(now.year, now.month));

    final ratio = limit > 0 ? spent / limit : 0.0;
    final remaining = limit - spent;
    final isOver = remaining < 0;
    final daysInMonth = DateTime(startMonth.year, startMonth.month + 1, 0).day;
    final daily = limit > 0 ? limit / daysInMonth : 0.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment(-0.5, -1),
          end: Alignment(0.5, 1),
          colors: [Colors.white, AppColors.cardTint],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x1A000000), blurRadius: 6, spreadRadius: -1, offset: Offset(0, 4)),
          BoxShadow(color: Color(0x1A000000), blurRadius: 4, spreadRadius: -2, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_graph_rounded, size: 18, color: AppColors.positive),
              const SizedBox(width: 8),
              Text(
                'LIVE PREVIEW',
                style: AppTextStyles.label.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive ? 'Active Cycle' : 'Starts ${Formatters.monthYear(startMonth)}',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.positive,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  categoryName == null ? 'Your Budget' : '$categoryName Budget',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.heading,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Formatters.currency(limit),
                style: AppTextStyles.heading.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.positive,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          BudgetBar(
            fraction: limit > 0 ? (ratio < 0.02 ? 0.02 : ratio) : 0,
            color: isOver ? AppColors.negative : AppColors.primary,
            height: 10,
            trackColor: AppColors.blueTintSoft,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${Formatters.currency(spent)} spent (${(ratio * 100).round()}%)',
                style: AppTextStyles.caption,
              ),
              Text(
                isOver
                    ? '${Formatters.currency(-remaining)} over budget'
                    : '${Formatters.currency(remaining)} remaining',
                style: AppTextStyles.caption.copyWith(
                  color: isOver ? AppColors.negative : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (limit > 0) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline_rounded, size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                        ),
                        children: [
                          const TextSpan(text: 'You will have approximately '),
                          TextSpan(
                            text: Formatters.currency(daily),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.positive,
                            ),
                          ),
                          const TextSpan(text: ' daily allowance.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}