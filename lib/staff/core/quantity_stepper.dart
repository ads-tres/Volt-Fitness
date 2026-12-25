import 'package:material_ui/material_ui.dart';

import '../../core/localization/l10n.dart';

/// How many of something is on a line, one more or one fewer at a time.
/// One fewer than one removes the line. The keys are `line-fewer-{name}`,
/// `line-quantity-{name}` and `line-more-{name}`.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.name,
    required this.quantity,
    required this.most,
    required this.onChanged,
    required this.onRemove,
  });

  final Object name;
  final int quantity;
  final int most;

  /// Null while saving, and so is [onRemove].
  final ValueChanged<int>? onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final change = onChanged;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: Key('line-fewer-$name'),
          tooltip: quantity == 1 ? l10n.deskInvoiceRemoveLine : l10n.deskInvoiceFewer,
          onPressed: quantity == 1
              ? onRemove
              : change == null
              ? null
              : () => change(quantity - 1),
          icon: Icon(quantity == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded),
        ),
        Text('$quantity', key: Key('line-quantity-$name'), style: Theme.of(context).textTheme.titleSmall),
        IconButton(
          key: Key('line-more-$name'),
          tooltip: l10n.deskInvoiceMore,
          onPressed: change == null || quantity >= most ? null : () => change(quantity + 1),
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}
