import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../core/desk_session.dart';
import '../../../core/form_sheet.dart';
import '../data/desk_shop_repository.dart';
import '../domain/desk_shop.dart';

/// Records what came in at [branch] of the [products]. Answers how many
/// products came, or null when nothing was recorded.
Future<int?> showDeliverySheet(BuildContext context, DeskBranch branch, List<StockItem> products) =>
    showFormSheet<int>(context, _DeliverySheet(branch: branch, products: products));

class _DeliverySheet extends ConsumerStatefulWidget {
  const _DeliverySheet({required this.branch, required this.products});

  final DeskBranch branch;
  final List<StockItem> products;

  @override
  ConsumerState<_DeliverySheet> createState() => _DeliverySheetState();
}

class _DeliverySheetState extends ConsumerState<_DeliverySheet> {
  late final _came = {for (final product in widget.products) product.id: TextEditingController()};
  final _note = TextEditingController();
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [..._came.values, _note]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final quantities = {
      for (final MapEntry(key: id, value: typed) in _came.entries)
        if (int.tryParse(typed.text) case final many? when many > 0) id: many,
    };
    if (quantities.isEmpty) {
      setState(() => _error = l10n.shopReceiveNothing);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(deskShopRepositoryProvider).receive(quantities, note: _note.text);
      navigator.pop(quantities.length);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return FormSheet(
      name: 'delivery',
      title: l10n.shopReceive,
      body: l10n.shopReceiveBody(widget.branch.name),
      saveLabel: l10n.shopReceive,
      isSaving: _saving,
      onSave: _save,
      error: _error,
      children: [
        for (final product in widget.products)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: textTheme.titleSmall),
                      Text(l10n.shopLeft(product.leftAt(widget.branch.id)), style: textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 96,
                  child: TextField(
                    key: Key('came-${product.id}'),
                    controller: _came[product.id],
                    enabled: !_saving,
                    // The API takes up to 9,999 of one product.
                    maxLength: 4,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() => _error = null),
                    decoration: const InputDecoration(hintText: '0', counterText: ''),
                  ),
                ),
              ],
            ),
          ),
        FieldLabel(
          l10n.shopReceiveNote,
          child: TextField(
            key: const Key('delivery-note'),
            controller: _note,
            enabled: !_saving,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(counterText: ''),
          ),
        ),
      ],
    );
  }
}
