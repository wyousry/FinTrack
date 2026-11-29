import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:fintrack/core/widgets/app_card.dart';
import 'package:fintrack/core/widgets/app_header_bar.dart';
import 'package:fintrack/core/widgets/app_search_field.dart';
import 'package:fintrack/features/transactions/model/category.dart';
import 'package:fintrack/features/transactions/model/transaction_filter.dart';
import 'package:fintrack/features/transactions/model/transaction_model.dart';
import 'package:fintrack/features/transactions/model/transaction_type.dart';
import 'package:fintrack/features/transactions/view/category_style.dart';
import 'package:fintrack/features/transactions/viewmodel/transaction_filter_cubit.dart';
import 'package:fintrack/features/transactions/viewmodel/transaction_filter_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class TransactionFilterArgs {
  const TransactionFilterArgs({required this.all, required this.current});

  final List<TransactionModel> all;
  final TransactionFilter current;
}

class TransactionFilterScreen extends StatelessWidget {
  const TransactionFilterScreen({super.key, required this.args});

  final TransactionFilterArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TransactionFilterCubit(all: args.all, initial: args.current),
      child: const _FilterView(),
    );
  }
}

class _FilterView extends StatefulWidget {
  const _FilterView();

  @override
  State<_FilterView> createState() => _FilterViewState();
}

class _FilterViewState extends State<_FilterView> {
  late final TextEditingController _searchController;
  late final TextEditingController _minController;
  late final TextEditingController _maxController;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<TransactionFilterCubit>();
    final filter = cubit.state.filter;
    _searchController = TextEditingController(text: filter.query);
    _minController = TextEditingController(text: (filter.minAmount ?? 0).round().toString());
    _maxController = TextEditingController(
      text: (filter.maxAmount ?? cubit.amountBound).round().toString(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  void _apply() {
    FocusScope.of(context).unfocus();
    context.pop(context.read<TransactionFilterCubit>().state.filter);
  }

  void _close() => context.pop();

  void _reset() {
    final cubit = context.read<TransactionFilterCubit>();
    FocusScope.of(context).unfocus();
    cubit.reset();
    _searchController.clear();
    _minController.text = '0';
    _maxController.text = cubit.amountBound.round().toString();
  }
  void _syncControllers(TransactionFilterCubit cubit, TransactionFilter filter) {
    _syncAmount(_minController, filter.minAmount ?? 0);
    _syncAmount(_maxController, filter.maxAmount ?? cubit.amountBound);
  }

  void _syncAmount(TextEditingController controller, double value) {
    if (controller.text.isEmpty) return;
    final parsed = double.tryParse(controller.text);
    if (parsed != value.roundToDouble()) controller.text = value.round().toString();
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final cubit = context.read<TransactionFilterCubit>();
    final now = DateTime.now();
    final bounds = cubit.state.filter.resolvedBounds(now);
    final current = (isFrom ? bounds?.from : bounds?.to) ?? now;

    final picked = await showDatePicker(
      context: context,
      initialDate: current.isAfter(now) ? now : current,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked == null) return;

    if (isFrom) {
      cubit.customFromChanged(picked);
    } else {
      cubit.customToChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top + AppHeaderBar.height;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocConsumer<TransactionFilterCubit, TransactionFilterState>(
        listenWhen: (prev, curr) => prev.filter != curr.filter,
        listener: (context, state) =>
            _syncControllers(context.read<TransactionFilterCubit>(), state.filter),
        builder: (context, state) {
          final cubit = context.read<TransactionFilterCubit>();
          final filter = state.filter;

          return Stack(
            children: [
              Positioned.fill(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(16, topPadding + 16, 16, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSearchField(
                        controller: _searchController,
                        hintText: 'Search transactions...',
                        heavyShadow: true,
                        onChanged: cubit.queryChanged,
                      ),
                      const SizedBox(height: 24),
                      _SummaryBadge(total: cubit.totalCount, active: filter.activeCount),
                      const SizedBox(height: 24),
                      _TypeSection(selected: filter.type, onChanged: cubit.typeChanged),
                      const SizedBox(height: 24),
                      _CategorySection(
                        type: filter.type,
                        selectedIds: filter.categoryIds,
                        onToggle: cubit.toggleCategory,
                        onClear: cubit.clearCategories,
                      ),
                      const SizedBox(height: 24),
                      _DateSection(
                        filter: filter,
                        onPreset: cubit.presetSelected,
                        onPickFrom: () => _pickDate(isFrom: true),
                        onPickTo: () => _pickDate(isFrom: false),
                      ),
                      const SizedBox(height: 24),
                      _AmountSection(
                        filter: filter,
                        bound: cubit.amountBound,
                        histogram: cubit.histogram,
                        minController: _minController,
                        maxController: _maxController,
                        onMinChanged: (text) =>
                            cubit.minAmountChanged(double.tryParse(text) ?? 0),
                        onMaxChanged: (text) => cubit.maxAmountChanged(
                          double.tryParse(text) ?? cubit.amountBound,
                        ),
                        onRangeChanged: cubit.rangeChanged,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: AppHeaderBar(
                  title: 'Filter Transactions',
                  onBack: _close,
                  trailing: IconButton(
                    onPressed: _apply,
                    tooltip: 'Apply',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                    icon: const Icon(Icons.check_rounded, size: 20, color: AppColors.primary),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _BottomBar(
                  resultCount: state.resultCount,
                  onReset: _reset,
                  onApply: _apply,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryBadge extends StatelessWidget {
  const _SummaryBadge({required this.total, required this.active});

  final int total;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.tune_rounded, size: 16, color: AppColors.positive),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Precision Filtering', style: AppTextStyles.body),
                Text('Narrowing $total total records', style: AppTextStyles.caption),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              active == 1 ? '1 Active Filter' : '$active Active Filters',
              style: AppTextStyles.label.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.hint,
    this.hintColor,
  });

  final IconData icon;
  final String title;
  final String hint;
  final Color? hintColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textPrimary),
        const SizedBox(width: 8),
        Text(title, style: AppTextStyles.body),
        const Spacer(),
        Text(
          hint,
          style: AppTextStyles.caption.copyWith(color: hintColor ?? AppColors.textSecondary),
        ),
      ],
    );
  }
}
class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 40,
    this.fontSize = 14,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: height,
            alignment: Alignment.center,
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(
                fontSize: fontSize,
                color: selected ? AppColors.onPrimary : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeSection extends StatelessWidget {
  const _TypeSection({required this.selected, required this.onChanged});

  final TransactionType? selected;
  final ValueChanged<TransactionType?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          icon: Icons.swap_horiz_rounded,
          title: 'Transaction Type',
          hint: 'Single Choice',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ChoiceButton(
                label: 'All',
                selected: selected == null,
                onTap: () => onChanged(null),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ChoiceButton(
                label: 'Expense',
                selected: selected == TransactionType.expense,
                onTap: () => onChanged(TransactionType.expense),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ChoiceButton(
                label: 'Income',
                selected: selected == TransactionType.income,
                onTap: () => onChanged(TransactionType.income),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.type,
    required this.selectedIds,
    required this.onToggle,
    required this.onClear,
  });

  final TransactionType? type;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggle;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final categories = DefaultCategories.forFilter(type);
    final nameCounts = <String, int>{};
    for (final c in categories) {
      nameCounts[c.name] = (nameCounts[c.name] ?? 0) + 1;
    }
    String labelOf(Category c) => nameCounts[c.name]! > 1
        ? '${c.name} (${c.type == TransactionType.income ? 'Income' : 'Expense'})'
        : c.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          icon: Icons.category_outlined,
          title: 'Category',
          hint: 'Multi-select',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterChipButton(
              label: 'All Categories',
              icon: Icons.done_all_rounded,
              selected: selectedIds.isEmpty,
              onTap: onClear,
            ),
            for (final c in categories)
              _FilterChipButton(
                label: labelOf(c),
                icon: CategoryStyle.of(c.id).icon,
                selected: selectedIds.contains(c.id),
                onTap: () => onToggle(c.id),
              ),
          ],
        ),
      ],
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.onPrimary : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected && icon != Icons.done_all_rounded ? Icons.check_rounded : icon,
                  size: 14,
                  color: foreground,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTextStyles.label.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateSection extends StatelessWidget {
  const _DateSection({
    required this.filter,
    required this.onPreset,
    required this.onPickFrom,
    required this.onPickTo,
  });

  final TransactionFilter filter;
  final ValueChanged<DatePreset> onPreset;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;

  static const Map<DatePreset, String> _labels = {
    DatePreset.thisMonth: 'This Month',
    DatePreset.lastMonth: 'Last Month',
    DatePreset.last30Days: 'Last 30 Days',
    DatePreset.custom: 'Custom Range',
  };

  Widget _preset(DatePreset preset) {
    return Expanded(
      child: _ChoiceButton(
        label: _labels[preset]!,
        selected: filter.datePreset == preset,
        height: 32,
        fontSize: 12,
        onTap: () => onPreset(preset),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bounds = filter.resolvedBounds(DateTime.now());
    final preset = filter.datePreset;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          icon: Icons.calendar_month_outlined,
          title: 'Date Range',
          hint: preset == null ? 'All time' : _labels[preset]!,
        ),
        const SizedBox(height: 12),
        Row(children: [_preset(DatePreset.thisMonth), const SizedBox(width: 8), _preset(DatePreset.lastMonth)]),
        const SizedBox(height: 8),
        Row(children: [_preset(DatePreset.last30Days), const SizedBox(width: 8), _preset(DatePreset.custom)]),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _DateBox(label: 'From', date: bounds?.from, onTap: onPickFrom),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DateBox(label: 'To', date: bounds?.to, onTap: onPickTo),
            ),
          ],
        ),
      ],
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({required this.label, required this.date, required this.onTap});

  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final value = date;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 4),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(color: Color(0x0A0F172A), blurRadius: 5, offset: Offset(0, 2)),
            ],
          ),
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.positive),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        value == null ? 'Any date' : Formatters.filterDate(value),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label.copyWith(
                          color: value == null ? AppColors.textSecondary : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AmountSection extends StatelessWidget {
  const _AmountSection({
    required this.filter,
    required this.bound,
    required this.histogram,
    required this.minController,
    required this.maxController,
    required this.onMinChanged,
    required this.onMaxChanged,
    required this.onRangeChanged,
  });

  final TransactionFilter filter;
  final double bound;
  final List<double> histogram;
  final TextEditingController minController;
  final TextEditingController maxController;
  final ValueChanged<String> onMinChanged;
  final ValueChanged<String> onMaxChanged;
  final void Function(double start, double end) onRangeChanged;

  @override
  Widget build(BuildContext context) {
    final min = (filter.minAmount ?? 0).clamp(0, bound).toDouble();
    final max = (filter.maxAmount ?? bound).clamp(0, bound).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          icon: Icons.payments_outlined,
          title: 'Amount Span',
          hint: '${Formatters.currencyShort(min)} — ${Formatters.currencyShort(max)}',
          hintColor: AppColors.positive,
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(16),
          radius: 16,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _AmountInput(
                      label: 'Minimum',
                      controller: minController,
                      onChanged: onMinChanged,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _AmountInput(
                      label: 'Maximum',
                      controller: maxController,
                      onChanged: onMaxChanged,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _Histogram(values: histogram),
              const SizedBox(height: 8),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 6,
                  activeTrackColor: AppColors.primary,
                  inactiveTrackColor: AppColors.lavender,
                  rangeThumbShape: const _RingThumbShape(),
                  rangeTrackShape: const RoundedRectRangeSliderTrackShape(),
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: RangeSlider(
                  values: RangeValues(min, max),
                  min: 0,
                  max: bound,
                  onChanged: (values) => onRangeChanged(values.start, values.end),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('\$0', style: AppTextStyles.caption),
                    Text(Formatters.currencyShort(bound / 2), style: AppTextStyles.caption),
                    Text('${Formatters.currencyShort(bound)}+', style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AmountInput extends StatelessWidget {
  const _AmountInput({
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cardTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption),
          Row(
            children: [
              Text('\$', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  style: AppTextStyles.title,
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
class _Histogram extends StatelessWidget {
  const _Histogram({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    const maxHeight = 40.0;

    return SizedBox(
      height: maxHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final v in values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: 3 + (maxHeight - 3) * v,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1 + 0.8 * v),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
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
class _RingThumbShape extends RangeSliderThumbShape {
  const _RingThumbShape();

  static const double _radius = 10;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(_radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool? isOnTop,
    required SliderThemeData sliderTheme,
    TextDirection? textDirection,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final canvas = context.canvas;
    canvas.drawShadow(
      Path()..addOval(Rect.fromCircle(center: center, radius: _radius)),
      Colors.black,
      4,
      true,
    );
    canvas.drawCircle(center, _radius, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      _radius - 1,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(center, 3, Paint()..color = AppColors.positive);
  }
}


class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.resultCount,
    required this.onReset,
    required this.onApply,
  });

  final int resultCount;
  final VoidCallback onReset;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xF2FFFFFF),
        boxShadow: [
          BoxShadow(color: Color(0x0F0F172A), blurRadius: 24, offset: Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                flex: 1,
                child: Material(
                  color: AppColors.lavender,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onReset,
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.refresh_rounded, size: 16, color: AppColors.textPrimary),
                          const SizedBox(width: 6),
                          Text('Reset', style: AppTextStyles.body),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        blurRadius: 6,
                        spreadRadius: -1,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: onApply,
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        height: 48,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Apply Filters',
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.onPrimary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                resultCount == 1 ? '1 Result' : '$resultCount Results',
                                style: AppTextStyles.label.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}