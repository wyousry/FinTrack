import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/routing/app_router.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/amount_input.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:fintrack/core/utils/validators.dart';
import 'package:fintrack/core/widgets/app_card.dart';
import 'package:fintrack/core/widgets/app_header_bar.dart';
import 'package:fintrack/core/widgets/primary_button.dart';
import 'package:fintrack/features/auth/repository/auth_repository.dart';
import 'package:fintrack/features/budgets/repository/budget_repository.dart';
import 'package:fintrack/features/budgets/view/widgets/budget_preview_card.dart';
import 'package:fintrack/features/budgets/viewmodel/budget_form_cubit.dart';
import 'package:fintrack/features/budgets/viewmodel/budget_form_state.dart';
import 'package:fintrack/features/transactions/model/category.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';
import 'package:fintrack/features/transactions/model/transaction_type.dart';
import 'package:fintrack/features/transactions/view/category_picker_screen.dart';
import 'package:fintrack/features/transactions/view/category_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AddBudgetArgs {
  const AddBudgetArgs({
    this.existingCategoryIds = const {},
    this.transactions = const [],
  });

  final Set<String> existingCategoryIds;
  final List<TransactionModel> transactions;
}

class AddBudgetScreen extends StatelessWidget {
  const AddBudgetScreen({super.key, required this.args});

  final AddBudgetArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => BudgetFormCubit(
        authRepository: context.read<AuthRepository>(),
        budgetRepository: context.read<BudgetRepository>(),
        transactions: args.transactions,
        existingCategoryIds: args.existingCategoryIds,
      ),
      child: const _AddBudgetView(),
    );
  }
}

class _AddBudgetView extends StatefulWidget {
  const _AddBudgetView();

  @override
  State<_AddBudgetView> createState() => _AddBudgetViewState();
}

class _AddBudgetViewState extends State<_AddBudgetView> {
  final _amountController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.budgets);
    }
  }

  Future<void> _pickCategory() async {
    final cubit = context.read<BudgetFormCubit>();
    final picked = await context.push<Category>(
      AppRoutes.selectCategory,
      extra: CategoryPickerArgs(
        type: TransactionType.expense,
        selectedId: cubit.state.category?.id,
        expenseOnly: true,
      ),
    );
    if (picked != null) cubit.categorySelected(picked);
  }

  Future<void> _pickStartDate() async {
    final cubit = context.read<BudgetFormCubit>();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: cubit.state.startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: 'Select start month',
    );
    if (picked != null) cubit.startDateChanged(picked);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<BudgetFormCubit>().save();
  }

  void _onStateChanged(BuildContext context, BudgetFormState state) {
    if (state.status == BudgetFormStatus.success) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Budget created'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      _close(context);
    } else if (state.status == BudgetFormStatus.failure) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(state.errorMessage ?? 'Something went wrong.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top + AppHeaderBar.height;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocListener<BudgetFormCubit, BudgetFormState>(
        listenWhen: (prev, curr) => prev.status != curr.status,
        listener: _onStateChanged,
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(16, topPadding, 16, 32),
                child: BlocBuilder<BudgetFormCubit, BudgetFormState>(
                  builder: (context, state) {
                    final cubit = context.read<BudgetFormCubit>();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(0, 16, 0, 16),
                          child: Text(
                            'Set spending limits to keep your finances under control',
                            style: AppTextStyles.body.copyWith(
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        _CategoryTile(
                          category: state.category,
                          suggestions: _suggestions(state.category, cubit.existingCategoryIds),
                          errorText: state.categoryError,
                          onOpenPicker: _pickCategory,
                          onSelect: cubit.categorySelected,
                        ),
                        const SizedBox(height: 16),
                        _AmountCard(
                          controller: _amountController,
                          onChanged: cubit.amountChanged,
                          errorText: state.amountError,
                        ),
                        const SizedBox(height: 16),
                        const _PeriodCard(),
                        const SizedBox(height: 16),
                        _StartDateCard(
                          startDate: state.startDate,
                          onTap: _pickStartDate,
                        ),
                        const SizedBox(height: 20),
                        BudgetPreviewCard(
                          categoryName: state.category?.name,
                          limit: Validators.parseAmount(state.amountText) ?? 0,
                          spent: state.previewSpent,
                          startDate: state.startDate,
                        ),
                        const SizedBox(height: 24),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(color: Color(0x1A000000), blurRadius: 6, spreadRadius: -1, offset: Offset(0, 4)),
                              BoxShadow(color: Color(0x1A000000), blurRadius: 4, spreadRadius: -2, offset: Offset(0, 2)),
                            ],
                          ),
                          child: PrimaryButton(
                            label: 'Create Budget',
                            leadingIcon: Icons.add_circle_outline_rounded,
                            height: 52,
                            isLoading: state.isSaving,
                            onPressed: _submit,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AppHeaderBar(
                title: 'Add Budget',
                onBack: () => _close(context),
                trailing: IconButton(
                  onPressed: _submit,
                  tooltip: 'Save',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                  icon: const Icon(Icons.check_rounded, size: 20, color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  List<Category> _suggestions(Category? selected, Set<String> existing) {
    final available = DefaultCategories.expense
        .where((c) => !existing.contains(c.id) && c.id != selected?.id)
        .take(4);
    return [if (selected != null) selected, ...available];
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.suggestions,
    required this.errorText,
    required this.onOpenPicker,
    required this.onSelect,
  });

  final Category? category;
  final List<Category> suggestions;
  final String? errorText;
  final VoidCallback onOpenPicker;
  final ValueChanged<Category> onSelect;

  @override
  Widget build(BuildContext context) {
    final style = category == null ? null : CategoryStyle.of(category!.id);

    return AppCard(
      padding: const EdgeInsets.all(16),
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Select Category', style: AppTextStyles.label),
          InkWell(
            onTap: onOpenPicker,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: style?.tint ?? AppColors.avatarBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      style?.icon ?? Icons.category_outlined,
                      size: 18,
                      color: style?.iconColor ?? AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category?.name ?? 'Choose a category',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body.copyWith(
                            color: category == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          category?.description.isNotEmpty == true
                              ? category!.description
                              : 'e.g. Entertainment, Dining, Transport',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                errorText!,
                style: AppTextStyles.caption.copyWith(color: AppColors.negative),
              ),
            ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: suggestions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final c = suggestions[index];
                return Center(
                  child: _SuggestionChip(
                    category: c,
                    selected: c.id == category?.id,
                    onTap: () => onSelect(c),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.positive : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary.withValues(alpha: 0.15) : AppColors.avatarBg,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CategoryStyle.of(category.id).icon, size: 14, color: foreground),
                const SizedBox(width: 4),
                Text(
                  category.name,
                  style: AppTextStyles.label.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({
    required this.controller,
    required this.onChanged,
    required this.errorText,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? errorText;

  static const TextStyle _amountStyle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.7,
    height: 36 / 28,
    color: AppColors.textPrimary,
  );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Budget Limit Amount', style: AppTextStyles.label),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Text(
                  '\$',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.56,
                    height: 36 / 28,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onChanged,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [AmountInputFormatter()],
                    cursorColor: AppColors.positive,
                    style: _amountStyle,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: '0.00',
                      hintStyle: _amountStyle.copyWith(
                        color: AppColors.textSecondary.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                errorText!,
                style: AppTextStyles.caption.copyWith(color: AppColors.negative),
              ),
            ),
          const Text(
            'Tap amount to edit target cap for this envelope',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
class _PeriodCard extends StatelessWidget {
  const _PeriodCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Budget Period', style: AppTextStyles.label),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.avatarBg,
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Row(
              children: [
                _PeriodOption(label: 'Weekly', selected: false),
                _PeriodOption(label: 'Monthly', selected: true),
                _PeriodOption(label: 'Yearly', selected: false),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Weekly and yearly budgets are coming soon.',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

class _PeriodOption extends StatelessWidget {
  const _PeriodOption({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Opacity(
        opacity: selected ? 1 : 0.5,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(40),
            boxShadow: selected
                ? const [BoxShadow(color: Color(0x0D000000), blurRadius: 1, offset: Offset(0, 1))]
                : null,
          ),
          child: Text(
            label,
            style: AppTextStyles.body.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _StartDateCard extends StatelessWidget {
  const _StartDateCard({required this.startDate, required this.onTap});

  final DateTime startDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      radius: 12,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.blueTint.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.slate),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Start Date', style: AppTextStyles.label),
                Text(Formatters.budgetStartLabel(startDate), style: AppTextStyles.body),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.edit_calendar_outlined, size: 18, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}