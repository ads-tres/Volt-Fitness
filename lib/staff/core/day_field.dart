import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';

/// A day to choose in a form, or with another [icon] a time: tapping it
/// opens a calendar or a clock. [onClear] puts
/// back what it said before a day was chosen.
class DayField extends StatelessWidget {
  const DayField({
    super.key,
    required this.text,
    required this.onTap,
    this.hasError = false,
    this.onClear,
    this.clearTooltip,
    this.icon = Icons.calendar_today_rounded,
  });

  final String text;
  final VoidCallback? onTap;
  final bool hasError;
  final VoidCallback? onClear;
  final String? clearTooltip;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.canvasTop,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
      side: BorderSide(color: hasError ? AppColors.danger : AppColors.line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.control),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(child: Text(text, style: Theme.of(context).textTheme.titleSmall)),
            if (onClear != null)
              IconButton(tooltip: clearTooltip, onPressed: onClear, icon: const Icon(Icons.close_rounded, size: 18)),
            Icon(icon, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    ),
  );
}
