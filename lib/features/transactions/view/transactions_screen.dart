// lib/features/transactions/view/transactions_screen.dart

import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/routing/app_router.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:fintrack/core/widgets/app_search_field.dart';
import 'package:fintrack/core/widgets/empty_state.dart';
import 'package:fintrack/core/widgets/error_state.dart';
import 'package:fintrack/core/widgets/main_app_bar.dart';
import 'package:fintrack/features/auth/repository/auth_repository.dart';
import 'package:fintrack/features/transactions/model/transaction_filter.dart';
import 'package:fintrack/features/transactions/model/transaction_group.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';
import 'package:fintrack/features/transactions/model/transaction_type.dart';
import 'package:fintrack/features/transactions/repository/transaction_repository.dart';
import 'package:fintrack/features/transactions/view/transaction_filter_screen.dart';
import 'package:fintrack/features/transactions/view/widgets/transaction_list_item.dart';
import 'package:fintrack/features/transactions/view/widgets/transaction_type_tabs.dart';
import 'package:fintrack/features/transactions/viewmodel/transactions_cubit.dart';
import 'package:fintrack/features/transactions/viewmodel/transactions_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => TransactionsCubit(
        authRepository: context.read<AuthRepository>(),
        transactionRepository: context.read<TransactionRepository>(),
      )..start(),
      child: const _TransactionsView(),
    );
  }
}

class _TransactionsView extends StatefulWidget {
  const _TransactionsView();

  @override
  State<_TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends State<_TransactionsView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilter() async {
    final cubit = context.read<TransactionsCubit>();
    final result = await context.push<TransactionFilter>(
      AppRoutes.filterTransactions,
      extra: TransactionFilterArgs(all: cubit.state.all, current: cubit.state.filter),
    );
    if (result == null || !mounted) return;
    _searchController.text = result.query;
    cubit.applyFilter(result);
  }

  void _clearFilters() {
    _searchController.clear();
    context.read<TransactionsCubit>().clearFilters();
  }

  void _addTransaction() {
    context.push(AppRoutes.addTransaction, extra: TransactionType.expense);
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top + MainAppBar.height;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton(
        onPressed: _addTransaction,
        tooltip: 'Add transaction',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 26),
      ),
      body: BlocBuilder<TransactionsCubit, TransactionsState>(
        builder: (context, state) {
          return Stack(
            children: [
              Positioned.fill(child: _buildBody(context, state, topPadding)),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: MainAppBar(
                  title: 'Transactions',
                  onAvatarTap: () => context.go(AppRoutes.profile),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, TransactionsState state, double topPadding) {
    final cubit = context.read<TransactionsCubit>();

    if (state.status == TransactionsStatus.failure) {
      return Padding(
        padding: EdgeInsets.only(top: topPadding),
        child: ErrorState(
          message: state.errorMessage ?? 'Please try again.',
          onRetry: cubit.start,
        ),
      );
    }
    if (state.status == TransactionsStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final items = <_FeedEntry>[
      for (final group in state.groups) ...[
        _FeedEntry.header(group),
        for (final t in group.transactions) _FeedEntry.item(t),
      ],
    ];

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppSearchField(
                        controller: _searchController,
                        hintText: 'Search transactions...',
                        onChanged: cubit.setQuery,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterButton(
                      activeCount: state.filter.advancedCount,
                      onTap: _openFilter,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TransactionTypeTabs(type: state.filter.type, onChanged: cubit.setType),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: state.hasAny
                  ? EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No matching transactions',
                      message: 'Try changing your search or filters.',
                      actionLabel: 'Clear filters',
                      onAction: _clearFilters,
                    )
                  : EmptyState(
                      icon: Icons.receipt_long_rounded,
                      title: 'No transactions yet',
                      message: 'Add your first transaction to start tracking your spending.',
                      actionLabel: 'Add Transaction',
                      onAction: _addTransaction,
                    ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final entry = items[index];
                final group = entry.group;
                if (group != null) {
                  return Padding(
                    padding: EdgeInsets.only(top: index == 0 ? 0 : 8, bottom: 8),
                    child: _GroupHeader(
                      day: group.day,
                      count: group.transactions.length,
                    ),
                  );
                }
                final t = entry.transaction!;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TransactionListItem(
                    transaction: t,
                    onTap: () => context.push(AppRoutes.transactionDetailsPath(t.id)),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
class _FeedEntry {
  const _FeedEntry.header(TransactionGroup this.group) : transaction = null;
  const _FeedEntry.item(TransactionModel this.transaction) : group = null;

  final TransactionGroup? group;
  final TransactionModel? transaction;
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.day, required this.count});

  final DateTime day;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Text(
            Formatters.dayLabel(day),
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.55,
            ),
          ),
          const Spacer(),
          Text(count == 1 ? '1 item' : '$count items', style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.activeCount, required this.onTap});

  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Color(0x0D000000), blurRadius: 1, offset: Offset(0, 1)),
              ],
            ),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.tune_rounded, size: 20, color: AppColors.textPrimary),
                ),
              ),
            ),
          ),
          if (activeCount > 0)
            Positioned(
              top: -4,
              right: -4,
              child: IgnorePointer(
                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$activeCount',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}