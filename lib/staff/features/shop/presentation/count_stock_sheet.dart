import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/desk_session.dart';
import '../../../core/form_sheet.dart';
import '../../scan/presentation/check_in_result.dart';
import '../data/desk_shop_repository.dart';
import '../domain/desk_shop.dart';

/// A count, and how far it was from what was expected.
typedef StockCount = ({int counted, int difference});

/// "2 missing", "1 more than expected" or "Matches".
String stockDifference(AppLocalizations l10n, int difference) => switch (difference) {
  0 => l10n.cashMatches,
  < 0 => l10n.shopCountShort(-difference),
  _ => l10n.shopCountOver(difference),
};

/// Counts a product on the shelf at [branch], for owners and managers.
Future<StockCount?> showCountStockSheet(BuildContext context, DeskBranch branch, StockItem product) =>
    showFormSheet<StockCount>(context, _CountStockSheet(branch: branch, product: product));

class _CountStockSheet extends ConsumerStatefulWidget {
  const _CountStockSheet({required this.branch, required this.product});

  final DeskBranch branch;
  final StockItem product;

  @override
  ConsumerState<_CountStockSheet> createState() => _CountStockSheetState();
}

class _CountStockSheetState extends ConsumerState<_CountStockSheet> {
  final _counted = TextEditingController();
  final _note = TextEditingController();
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _counted.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final counted = int.tryParse(_counted.text);
    if (counted == null) {
      setState(() => _error = l10n.shopCountInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final difference = await ref.read(deskShopRepositoryProvider).count(widget.product.id, counted, note: _note.text);
      navigator.pop((counted: counted, difference: difference));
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
    final expected = widget.product.leftAt(widget.branch.id);
    final difference = switch (int.tryParse(_counted.text)) {
      final counted? => counted - expected,
      null => null,
    };
    return FormSheet(
      name: 'count',
      title: l10n.shopCountTitle(widget.product.name),
      body: l10n.shopCountBody(widget.branch.name, '$expected'),
      saveLabel: l10n.shopCount,
      isSaving: _saving,
      onSave: _save,
      error: _error,
      children: [
        FieldLabel(
          l10n.cashCounted,
          child: TextField(
            key: const Key('stock-counted'),
            controller: _counted,
            autofocus: true,
            enabled: !_saving,
            maxLength: 6,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(counterText: ''),
          ),
        ),
        if (difference != null) ...[
          const SizedBox(height: 6),
          Text(
            stockDifference(l10n, difference),
            key: const Key('stock-difference'),
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: difference == 0 ? CheckInResultView.letInColor : AppColors.attention),
          ),
        ],
        const SizedBox(height: 12),
        FieldLabel(
          l10n.cashNoteOptional,
          child: TextField(
            key: const Key('stock-note'),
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
