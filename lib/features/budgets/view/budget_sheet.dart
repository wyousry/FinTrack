import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/amount_input.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:fintrack/core/utils/validators.dart';
import 'package:fintrack/core/widgets/app_text_field.dart';
import 'package:fintrack/core/widgets/confirmation_dialog.dart';
import 'package:fintrack/core/widgets/field_label.dart';
import 'package:fintrack/core/widgets/primary_button.dart';
import 'package:fintrack/core/widgets/sheet_frame.dart';
import 'package:fintrack/features/auth/repository/auth_repository.dart';
import 'package:fintrack/features/budgets/model/budget_summary.dart';
import 'package:fintrack/features/budgets/repository/budget_repository.dart';
import 'package:fintrack/features/budgets/viewmodel/budget_actions_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<void> showBudgetSheet(BuildContext context, BudgetProgress progress) {
  final authRepository = context.read<AuthRepository>();
  final budgetRepository = context.read<BudgetRepository>();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => BlocProvider(
      create: (_) => BudgetActionsCubit(
        authRepository: authRepository,
        budgetRepository: budgetRepository,
      ),
      child: _BudgetSheet(progress: progress),
    ),
  );
}

class _BudgetSheet extends StatefulWidget {
  const _BudgetSheet({required this.progress});

  final BudgetProgress progress;

  @override
  State<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends State<_BudgetSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController = TextEditingController(
    text: AmountInput.format(widget.progress.limit),
  );

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<BudgetActionsCubit>().updateAmount(
          budgetId: widget.progress.budget.id,
          amount: Validators.parseAmount(_amountController.text)!,
        );
  }

  Future<void> _confirmDelete() async {
    final cubit = context.read<BudgetActionsCubit>();
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete budget?',
      message:
          'Are you sure you want to delete the ${widget.progress.budget.categoryName} budget?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed) cubit.delete(widget.progress.budget.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.progress;

    return BlocConsumer<BudgetActionsCubit, BudgetActionsState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == BudgetActionStatus.success) Navigator.of(context).pop();
      },
      builder: (context, state) {
        return SheetFrame(
          title: '${p.budget.categoryName} budget',
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Formatters.currency(p.spent)} spent of ${Formatters.currency(p.limit)}',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 16),
                const FieldLabel('New monthly limit'),
                const SizedBox(height: 6),
                AppTextField(
                  controller: _amountController,
                  hintText: '500',
                  prefixIcon: Icons.attach_money_rounded,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.done,
                  validator: Validators.positiveAmount,
                  onFieldSubmitted: (_) => _submit(),
                ),
                if (state.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      state.errorMessage!,
                      style: AppTextStyles.label.copyWith(color: AppColors.negative),
                    ),
                  ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Update Limit',
                  height: 48,
                  isLoading: state.isSaving,
                  onPressed: _submit,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: state.isSaving ? null : _confirmDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Delete budget'),
                    style: TextButton.styleFrom(foregroundColor: AppColors.negative),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}