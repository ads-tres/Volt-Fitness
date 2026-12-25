import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/design/widgets/controls.dart';

/// Opens [sheet], a [FormSheet], over the page.
Future<T?> showFormSheet<T>(BuildContext context, Widget sheet) {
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

/// The frame of a sheet with a form: what it does, its fields, what was
/// refused, and the button that does it, with the key `save-{name}`.
class FormSheet extends StatelessWidget {
  const FormSheet({
    super.key,
    required this.name,
    required this.title,
    required this.body,
    required this.saveLabel,
    required this.isSaving,
    required this.onSave,
    required this.children,
    this.error,
  });

  final String name;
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
              key: Key('save-$name'),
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

/// A titled choice of one of [options] in a form, with what was refused
/// about it.
class FormChoice<T> extends StatelessWidget {
  const FormChoice({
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
