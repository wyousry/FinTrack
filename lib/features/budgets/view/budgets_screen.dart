import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/routing/app_router.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/widgets/app_card.dart';
import 'package:fintrack/core/widgets/empty_state.dart';
import 'package:fintrack/core/widgets/error_state.dart';
import 'package:fintrack/core/widgets/main_app_bar.dart';
import 'package:fintrack/core/widgets/month_picker_button.dart';
import 'package:fintrack/core/widgets/primary_button.dart';
import 'package:fintrack/features/auth/repository/auth_repository.dart';
import 'package:fintrack/features/budgets/repository/budget_repository.dart';
import 'package:fintrack/features/budgets/view/add_budget_screen.dart';
import 'package:fintrack/features/budgets/view/budget_sheet.dart';
import 'package:fintrack/features/budgets/view/widgets/budget_category_card.dart';
import 'package:fintrack/features/budgets/view/widgets/budget_insight_card.dart';
import 'package:fintrack/features/budgets/view/widgets/budget_overview_card.dart';
import 'package:fintrack/features/budgets/viewmodel/budgets_cubit.dart';
import 'package:fintrack/features/budgets/viewmodel/budgets_state.dart';
import 'package:fintrack/features/transactions/repository/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => BudgetsCubit(
        authRepository: context.read<AuthRepository>(),
        budgetRepository: context.read<BudgetRepository>(),
        transactionRepository: context.read<TransactionRepository>(),
      )..start(),
      child: const _BudgetsView(),
    );
  }
}

class _BudgetsView extends StatelessWidget {
  const _BudgetsView();

  void _addBudget(BuildContext context, BudgetsState state) {
    context.push(
      AppRoutes.addBudget,
      extra: AddBudgetArgs(
        existingCategoryIds: {for (final b in state.budgets) b.categoryId},
        transactions: state.transactions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top + MainAppBar.height;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<BudgetsCubit, BudgetsState>(
        builder: (context, state) {
          return Stack(
            children: [
              Positioned.fill(child: _buildBody(context, state, topPadding)),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: MainAppBar(
                  title: 'Budgets',
                  onAvatarTap: () => context.go(AppRoutes.profile),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, BudgetsState state, double topPadding) {
    final cubit = context.read<BudgetsCubit>();

    if (state.status == BudgetsStatus.failure) {
      return Padding(
        padding: EdgeInsets.only(top: topPadding),
        child: ErrorState(
          message: state.errorMessage ?? 'Please try again.',
          onRetry: cubit.start,
        ),
      );
    }
    if (state.status == BudgetsStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final summary = state.summary;
    final insight = summary.insight;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, topPadding, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Budgets',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.36,
                          height: 32 / 24,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Monthly Budget Plan',
                        style: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: Color(0xFF3C4A42),
                        ),
                      ),
                    ],
                  ),
                ),
                MonthPickerButton(
                  month: state.selectedMonth,
                  options: cubit.monthOptions,
                  onSelected: cubit.selectMonth,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (summary.isEmpty)
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 20),
              radius: 12,
              child: SizedBox(
                width: double.infinity,
                child: EmptyState(
                  icon: Icons.pie_chart_outline_rounded,
                  title: state.budgets.isNotEmpty ? 'No budgets this month' : 'No budgets yet',
                  message: state.budgets.isNotEmpty
                      ? 'Your budgets start in a later month.'
                      : 'Set spending limits for your categories to stay on track.',
                  actionLabel: 'Add Budget',
                  onAction: () => _addBudget(context, state),
                ),
              ),
            )
          else ...[
            BudgetOverviewCard(summary: summary),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text('Category Limits', style: AppTextStyles.heading),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.avatarBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${summary.items.length} active',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF3C4A42),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < summary.items.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              BudgetCategoryCard(
                progress: summary.items[i],
                onTap: () => showBudgetSheet(context, summary.items[i]),
              ),
            ],
            if (insight != null) ...[
              const SizedBox(height: 16),
              BudgetInsightCard(insight: insight),
            ],
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Add Budget',
              leadingIcon: Icons.add_rounded,
              height: 48,
              onPressed: () => _addBudget(context, state),
            ),
          ],
        ],
      ),
    );
  }
}