import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/day_field.dart';

/// Opens [sheet], a [LeadSheet], over the page.
Future<T?> showLeadSheet<T>(BuildContext context, Widget sheet) {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => sheet,
  );
}

/// The frame of a sheet about a lead: what it does, its fields, what was
/// refused, and the button that does it, with the key `save-lead`.
class LeadSheet extends StatelessWidget {
  const LeadSheet({
    super.key,
    required this.title,
    required this.body,
    required this.saveLabel,
    required this.isSaving,
    required this.onSave,
    required this.children,
    this.error,
  });

  final String title;
  final String body;
  final String saveLabel;
  final bool isSaving;
  final VoidCallback? onSave;
  final List<Widget> children;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(body, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            ...children,
            if (error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              key: const Key('save-lead'),
              label: saveLabel,
              isLoading: isSaving,
              onPressed: isSaving ? null : onSave,
            ),
          ],
        ),
      ),
    );
  }
}

/// A titled choice of one of [options] in a lead's sheet, with what was
/// refused about it.
class LeadChoice<T> extends StatelessWidget {
  const LeadChoice({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.error,
  });

  final String title;
  final List<(T, String)> options;
  final T selected;

  /// Null while saving.
  final ValueChanged<T>? onSelected;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (value, label) in options)
              ChoiceChip(
                label: Text(label),
                selected: selected == value,
                onSelected: onSelected == null ? null : (_) => onSelected!(value),
              ),
          ],
        ),
        if (error case final error?) Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
      ],
    );
  }
}

/// The next day to follow a lead up, from today on, or none.
class FollowUpDayField extends ConsumerWidget {
  const FollowUpDayField({super.key, required this.day, required this.onChanged, this.help, this.error});

  final LocalDate? day;

  /// Null while saving.
  final ValueChanged<LocalDate?>? onChanged;
  final String? help;
  final String? error;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final today = ref.read(todayProvider);
    final chosen = day;
    final picked = await showDatePicker(
      context: context,
      initialDate: (chosen == null || chosen.compareTo(today) < 0 ? today : chosen).toDateTime(),
      firstDate: today.toDateTime(),
      lastDate: today.addDays(365).toDateTime(),
    );
    if (picked != null) onChanged?.call(LocalDate.of(picked));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.leadFollowUpOn, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        DayField(
          key: const Key('lead-follow-up'),
          text: day == null ? l10n.leadNoDay : ref.watch(dateTextProvider).weekdayDate(day!),
          hasError: error != null,
          onTap: onChanged == null ? null : () => _pick(context, ref),
          clearTooltip: l10n.leadNoDay,
          onClear: day == null || onChanged == null ? null : () => onChanged!(null),
        ),
        if (error ?? help case final note?) ...[
          const SizedBox(height: 6),
          Text(
            note,
            style: textTheme.bodySmall?.copyWith(color: error == null ? AppColors.textSecondary : AppColors.danger),
          ),
        ],
      ],
    );
  }
}
