import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import '../volt_icons.dart';
import 'controls.dart';

/// A day to choose in a form, or with another [icon] a time: tapping it
/// opens a calendar or a clock. [onClear] puts back what it said before a
/// day was chosen.
class DayField extends StatelessWidget {
  const DayField({
    super.key,
    required this.text,
    required this.onTap,
    this.label,
    this.error,
    this.hasError = false,
    this.onClear,
    this.clearTooltip,
    this.icon = VoltIcons.calendar,
  });

  final String text;
  final VoidCallback? onTap;

  /// Over the field.
  final String? label;

  /// What was refused about it, under the field.
  final String? error;

  /// Marks it when what was refused is said elsewhere.
  final bool hasError;
  final VoidCallback? onClear;
  final String? clearTooltip;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final field = Material(
      color: AppColors.page,
      shape: StadiumBorder(
        side: BorderSide(color: hasError || error != null ? AppColors.attention : AppColors.outline, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: EdgeInsetsDirectional.only(start: 18, end: onClear == null ? 18 : 6),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: textTheme.titleMedium)),
              if (onClear != null)
                IconButton(
                  tooltip: clearTooltip,
                  onPressed: onClear,
                  style: IconButton.styleFrom(backgroundColor: Colors.transparent),
                  icon: const Icon(VoltIcons.close, size: 18),
                ),
            ],
          ),
        ),
      ),
    );
    final labelled = switch (label) {
      final label? => FieldLabel(label, child: field),
      null => field,
    };
    if (error == null) return labelled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [labelled, const SizedBox(height: 6), FormMessage(error!)],
    );
  }
}
