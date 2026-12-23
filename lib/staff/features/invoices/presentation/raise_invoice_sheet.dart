import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/clock.dart' as clock;
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../data/desk_invoices_repository.dart';
import '../domain/desk_invoice.dart';

/// Charges [member] for anything besides plans, then offers to take the
/// money. [onChanged] runs once the invoice is raised, and once it is paid.
Future<void> showRaiseInvoiceSheet(BuildContext context, PayingMember member, {required VoidCallback onChanged}) async {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  final raised = await showModalBottomSheet<DeskInvoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => RaiseInvoiceSheet(member: member),
  );
  if (raised == null) return;
  onChanged();
  if (!context.mounted) return;
  final languageCode = ProviderScope.containerOf(context, listen: false).read(languageCodeProvider);
  final done = context.l10n.deskInvoiceRaised(raised.number, raised.total.format(languageCode));
  if (raised.balanceDue.amountMinor > 0) {
    await showTakePaymentSheet(context, member, onPaid: onChanged, payFor: (DueKind.invoice, raised.id), note: done);
  } else {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
  }
}

/// A line being written: a charge from the price list, or one typed.
final class _Line {
  _Line.charge(DeskCharge this.charge);
  _Line.typed() : charge = null;

  final DeskCharge? charge;
  final description = TextEditingController();
  final price = TextEditingController();
  int quantity = 1;

  Money? get unitPrice => charge?.price ?? DeskPaymentsRepository.typedAmount(price.text);

  bool get isComplete => unitPrice != null && (charge != null || description.text.trim().isNotEmpty);

  NewInvoiceLine toNew() => switch (charge) {
    final charge? => NewInvoiceLine.charge(charge.id, quantity: quantity),
    null => NewInvoiceLine.other(description: description.text, unitPrice: unitPrice!, quantity: quantity),
  };

  void dispose() {
    description.dispose();
    price.dispose();
  }
}

class RaiseInvoiceSheet extends ConsumerStatefulWidget {
  const RaiseInvoiceSheet({super.key, required this.member});

  final PayingMember member;

  @override
  ConsumerState<RaiseInvoiceSheet> createState() => _RaiseInvoiceSheetState();
}

class _RaiseInvoiceSheetState extends ConsumerState<RaiseInvoiceSheet> {
  /// The API's limits.
  static const _mostLines = 20;
  static const _mostOfOne = 99;

  final _lines = <_Line>[];
  final _note = TextEditingController();
  LocalDate? _dueOn;
  var _raising = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  void _clearErrors() {
    _fieldErrors = const {};
    _error = null;
  }

  /// Tapping a charge again adds one more of it.
  void _add(DeskCharge charge) => setState(() {
    _clearErrors();
    final there = _lines.where((line) => line.charge?.id == charge.id).firstOrNull;
    if (there == null) {
      _lines.add(_Line.charge(charge));
    } else if (there.quantity < _mostOfOne) {
      there.quantity++;
    }
  });

  void _remove(_Line line) {
    setState(() {
      _clearErrors();
      _lines.remove(line);
    });
    // Its text fields are still on screen until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => line.dispose());
  }

  Money get _total => Money(
    _lines.fold(0, (sum, line) => sum + (line.unitPrice?.amountMinor ?? 0) * line.quantity),
    _lines.map((line) => line.unitPrice?.currency).nonNulls.firstOrNull ?? 'ETB',
  );

  Future<void> _pickDay() async {
    final today = ref.read(clock.todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (_dueOn ?? today.addDays(7)).toDateTime(),
      firstDate: today.toDateTime(),
      lastDate: today.addDays(365).toDateTime(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueOn = LocalDate.of(picked);
      _clearErrors();
    });
  }

  Future<void> _raise() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    if (!_lines.every((line) => line.isComplete)) {
      setState(() => _error = l10n.deskInvoiceLineMissing);
      return;
    }
    setState(() {
      _raising = true;
      _clearErrors();
    });
    try {
      final raised = await ref
          .read(deskInvoicesRepositoryProvider)
          .raise(widget.member.id, [for (final line in _lines) line.toNew()], dueOn: _dueOn, note: _note.text);
      navigator.pop(raised);
    } on Failure catch (failure) {
      if (!mounted) return;
      const shownByField = {'due_on', 'note'};
      final fieldErrors = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
      final general = fieldErrors.entries.where((entry) => !shownByField.contains(entry.key)).firstOrNull;
      setState(() {
        _raising = false;
        _fieldErrors = fieldErrors;
        _error = general?.value.firstOrNull ?? (fieldErrors.isEmpty ? failureMessage(l10n, failure) : null);
      });
    }
  }

  Widget _lineCard(int index, _Line line) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final unitPrice = line.unitPrice;
    return Container(
      key: ObjectKey(line),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.canvasTop,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (line.charge case final charge?)
            Text(charge.name, style: textTheme.titleSmall)
          else
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: Column(
                children: [
                  TextField(
                    key: Key('line-description-$index'),
                    controller: line.description,
                    enabled: !_raising,
                    maxLength: 200,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(_clearErrors),
                    decoration: InputDecoration(labelText: l10n.deskInvoiceLineFor, counterText: ''),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: Key('line-price-$index'),
                    controller: line.price,
                    enabled: !_raising,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                    onChanged: (_) => setState(_clearErrors),
                    decoration: InputDecoration(labelText: l10n.deskInvoiceLinePrice, suffixText: 'ETB'),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  unitPrice == null
                      ? ''
                      : Money(unitPrice.amountMinor * line.quantity, unitPrice.currency).format(languageCode),
                  style: textTheme.bodyMedium,
                ),
              ),
              IconButton(
                key: Key('line-fewer-$index'),
                tooltip: line.quantity == 1 ? l10n.deskInvoiceRemoveLine : l10n.deskInvoiceFewer,
                onPressed: _raising
                    ? null
                    : line.quantity == 1
                    ? () => _remove(line)
                    : () => setState(() => line.quantity--),
                icon: Icon(line.quantity == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded),
              ),
              Text('${line.quantity}', key: Key('line-quantity-$index'), style: textTheme.titleSmall),
              IconButton(
                key: Key('line-more-$index'),
                tooltip: l10n.deskInvoiceMore,
                onPressed: _raising || line.quantity == _mostOfOne ? null : () => setState(() => line.quantity++),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final charges = ref.watch(deskChargesProvider);
    final full = _lines.length >= _mostLines;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.request_quote_outlined),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.deskInvoiceFor(widget.member.name), style: textTheme.titleLarge)),
                ],
              ),
              const SizedBox(height: 6),
              Text(l10n.deskInvoiceBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              Text(l10n.deskInvoicePriceList, style: textTheme.titleSmall),
              const SizedBox(height: 8),
              switch (charges) {
                // Something can be typed without the list, so it is offered
                // whether or not the list loads.
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(deskChargesProvider),
                ),
                AsyncData(:final value) => Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final charge in value)
                      ActionChip(
                        key: Key('charge-${charge.id}'),
                        label: Text('${charge.name} · ${charge.price.format(languageCode)}'),
                        onPressed: _raising || (full && !_lines.any((line) => line.charge?.id == charge.id))
                            ? null
                            : () => _add(charge),
                      ),
                  ],
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.ink)),
                ),
              },
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('add-line'),
                  onPressed: _raising || full
                      ? null
                      : () => setState(() {
                          _clearErrors();
                          _lines.add(_Line.typed());
                        }),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.deskInvoiceSomethingElse),
                ),
              ),
              if (_lines.isNotEmpty) const SizedBox(height: 8),
              for (final (index, line) in _lines.indexed) _lineCard(index, line),
              ListTile(
                key: const Key('invoice-due'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_rounded),
                title: Text(l10n.dueDate),
                subtitle: switch (_fieldErrors['due_on']?.firstOrNull) {
                  final error? => Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
                  null => Text(switch (_dueOn) {
                    final day? => dates.date(day),
                    null => l10n.deskInvoiceNoDueDate,
                  }),
                },
                trailing: _dueOn == null
                    ? const Icon(Icons.chevron_right_rounded)
                    : IconButton(
                        tooltip: l10n.deskInvoiceNoDueDate,
                        onPressed: _raising ? null : () => setState(() => _dueOn = null),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                onTap: _raising ? null : () => unawaited(_pickDay()),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('invoice-note'),
                controller: _note,
                enabled: !_raising,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.invoiceNote,
                  helperText: l10n.deskInvoiceNoteHelp,
                  helperMaxLines: 2,
                  counterText: '',
                  errorText: _fieldErrors['note']?.firstOrNull,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: Text(l10n.total, style: textTheme.titleMedium)),
                  Text(_total.format(languageCode), key: const Key('invoice-total'), style: textTheme.titleMedium),
                ],
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
              ],
              const SizedBox(height: 16),
              PrimaryButton(
                label: l10n.deskRaiseInvoice,
                isLoading: _raising,
                onPressed: _raising || _lines.isEmpty ? null : _raise,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
