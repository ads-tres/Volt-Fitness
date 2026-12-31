import 'package:material_ui/material_ui.dart';

import '../../core/design/widgets/controls.dart';
import '../../core/design/widgets/sheet.dart';

/// Opens [sheet], a [FormSheet], over the page.
Future<T?> showFormSheet<T>(BuildContext context, Widget sheet) {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showAppSheet<T>(context, builder: (context) => sheet);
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
  Widget build(BuildContext context) => SheetFrame(
    title: title,
    body: body,
    children: [
      ...children,
      if (error case final error?) ...[const SizedBox(height: 14), FormMessage(error)],
      const SizedBox(height: 22),
      PrimaryButton(key: Key('save-$name'), label: saveLabel, isLoading: isSaving, onPressed: isSaving ? null : onSave),
    ],
  );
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
        Text(title, style: textTheme.labelLarge),
        const SizedBox(height: 8),
        PillChoice<T>(options: options, selected: selected, onSelected: onSelected),
        if (error case final error?) ...[const SizedBox(height: 6), FormMessage(error)],
      ],
    );
  }
}
