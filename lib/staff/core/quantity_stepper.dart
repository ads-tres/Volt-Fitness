import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/design/volt_icons.dart';
import '../../core/design/widgets/surfaces.dart';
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
    this.mayBeNone = false,
  });

  final Object name;
  final int quantity;
  final int most;

  /// Null while saving, and so is [onRemove].
  final ValueChanged<int>? onChanged;
  final VoidCallback? onRemove;

  /// Whether it stays in the list with none of it.
  final bool mayBeNone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final change = onChanged;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundButton(
          key: Key('line-fewer-$name'),
          icon: quantity == 1 && !mayBeNone ? VoltIcons.trash : VoltIcons.minus,
          tooltip: quantity == 1 ? l10n.deskInvoiceRemoveLine : l10n.deskInvoiceFewer,
          onPressed: quantity == 0
              ? null
              : quantity == 1
              ? onRemove
              : change == null
              ? null
              : () => change(quantity - 1),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44),
          child: Text(
            '$quantity',
            key: Key('line-quantity-$name'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        RoundButton(
          key: Key('line-more-$name'),
          icon: VoltIcons.plus,
          tooltip: l10n.deskInvoiceMore,
          background: AppColors.ink,
          color: Colors.white,
          onPressed: change == null || quantity >= most ? null : () => change(quantity + 1),
        ),
      ],
    );
  }
}
