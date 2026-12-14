import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/theme/app_text_styles.dart';
import 'package:fintrack/core/utils/formatters.dart';
import 'package:flutter/material.dart';

class MonthPickerButton extends StatelessWidget {
  const MonthPickerButton({
    super.key,
    required this.month,
    required this.options,
    required this.onSelected,
    this.background = AppColors.avatarBg,
  });

  final DateTime month;
  final List<DateTime> options;
  final ValueChanged<DateTime> onSelected;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<DateTime>(
      initialValue: month,
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem(value: option, child: Text(Formatters.monthYear(option))),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Color(0x0D000000), blurRadius: 1, offset: Offset(0, 1)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Formatters.monthYear(month),
              style: AppTextStyles.label.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}