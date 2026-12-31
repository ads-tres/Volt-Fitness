import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/agreed_parts.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/clock.dart' as clock;
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/day_field.dart';
import '../../../core/form_sheet.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/agreements_repository.dart';
import '../data/desk_payments_repository.dart';

/// What to say of a [sale] paid in parts, in one line: what is late, or
/// else the next part; null once every part is paid.
String? partsInShort(
  AppLocalizations l10n,
  DateText dates,
  String languageCode, {
  required String sale,
  required AgreedParts parts,
}) => switch (parts.next) {
  final next? when parts.isLate => l10n.deskLateWith(
    parts.lateAmount.format(languageCode),
    sale,
    dates.date(next.dueOn),
  ),
  final next? => l10n.deskNextPart(next.owed.format(languageCode), dates.date(next.dueOn)),
  null => null,
};

/// Agrees with [memberName] how they pay [due] in parts, within [limits]
/// for receptionists. Returns how many parts were agreed, or null.
Future<int?> showAgreePartsSheet(
  BuildContext context, {
  required String memberName,
  required DueItem due,
  required PartsLimits limits,
}) => showFormSheet<int>(context, AgreePartsSheet(memberName: memberName, due: due, limits: limits));

class AgreePartsSheet extends ConsumerStatefulWidget {
  const AgreePartsSheet({super.key, required this.memberName, required this.due, required this.limits});

  final String memberName;
  final DueItem due;
  final PartsLimits limits;

  @override
  ConsumerState<AgreePartsSheet> createState() => _AgreePartsSheetState();
}

class _AgreePartsSheetState extends ConsumerState<AgreePartsSheet> {
  final _note = TextEditingController();
  final _amounts = <TextEditingController>[];
  var _days = <LocalDate>[];
  var _saving = false;
  String? _error;

  /// One part only makes sense once something is paid.
  int get _fewest => widget.due.partPaid ? 1 : 2;

  /// Owners and managers may go past the gym's limits.
  bool get _pastTheLimits => ref.read(deskRolesProvider).mayCancel;

  int get _most => _pastTheLimits ? mostParts : widget.limits.mostParts;

  @override
  void initState() {
    super.initState();
    _note.text = widget.due.agreement?.note ?? '';
    if (_fewest <= _most) _suggest(_fewest);
  }

  @override
  void dispose() {
    _note.dispose();
    for (final amount in _amounts) {
      amount.dispose();
    }
    super.dispose();
  }

  void _suggest(int count) {
    final parts = suggestParts(
      widget.due.balanceDue,
      count,
      today: ref.read(clock.todayProvider),
      limits: widget.limits,
      firstAgreedOn: widget.due.agreement?.agreedOn,
    );
    while (_amounts.length < count) {
      _amounts.add(TextEditingController());
    }
    for (final (index, part) in parts.indexed) {
      _amounts[index].text = DeskPaymentsRepository.amountText(part.amount);
    }
    _days = [for (final part in parts) part.dueOn];
    _error = null;
  }

  /// The parts as typed, or null while an amount can't be read.
  List<PartToAgree>? get _parts {
    final parts = <PartToAgree>[];
    for (final (index, day) in _days.indexed) {
      final amount = DeskPaymentsRepository.typedAmount(_amounts[index].text, currency: widget.due.balanceDue.currency);
      if (amount == null) return null;
      parts.add((dueOn: day, amount: amount));
    }
    return parts;
  }

  Future<void> _pickDay(int index) async {
    final today = ref.read(clock.todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: _days[index].toDateTime(),
      firstDate: today.toDateTime(),
      lastDate: today.addDays(730).toDateTime(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _days[index] = LocalDate.of(picked);
      _error = null;
    });
  }

  Future<void> _save(List<PartToAgree> parts) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(agreementsRepositoryProvider).agree(widget.due.kind, widget.due.id, parts, note: _note.text);
      navigator.pop(parts.length);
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
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final due = widget.due;
    final limits = widget.limits;
    final parts = _parts;
    final left = parts?.fold(due.balanceDue.amountMinor, (left, part) => left - part.amount.amountMinor);
    final canChoose = _fewest <= _most;

    return FormSheet(
      name: 'parts',
      title: l10n.deskAgreePartsTitle(widget.memberName),
      body: l10n.deskAgreePartsBody(due.name, due.balanceDue.format(languageCode)),
      saveLabel: l10n.deskPartsSave,
      isSaving: _saving,
      error: _error,
      onSave: canChoose && parts != null && left == 0 ? () => unawaited(_save(parts)) : null,
      children: [
        if (!_pastTheLimits) ...[
          Text(
            limits.mostParts == 0 ? l10n.deskPartsNotYours : l10n.deskPartsLimit(limits.mostParts, limits.mostDays),
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
        ],
        if (canChoose) ...[
          if (due.parts != null) ...[
            Text(l10n.deskPartsReplace, style: textTheme.bodyMedium),
            const SizedBox(height: 12),
          ],
          FormChoice<int>(
            title: l10n.deskPartsHowMany,
            options: [for (var count = _fewest; count <= _most; count++) (count, '$count')],
            selected: _days.length,
            onSelected: _saving ? null : (count) => setState(() => _suggest(count)),
          ),
          for (final (index, day) in _days.indexed) ...[
            const SizedBox(height: 16),
            Text(l10n.deskPartNumber(index + 1), style: textTheme.titleSmall),
            const SizedBox(height: 6),
            DayField(
              key: Key('part-day-${index + 1}'),
              text: dates.weekdayDate(day),
              onTap: _saving ? null : () => _pickDay(index),
            ),
            const SizedBox(height: 8),
            FieldLabel(
              l10n.payAmountLabel,
              child: TextField(
                key: Key('part-amount-${index + 1}'),
                controller: _amounts[index],
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(suffixText: due.balanceDue.unit(languageCode)),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(key: const Key('parts-sum'), switch (left) {
            null => l10n.deskPartsFill,
            0 => l10n.deskPartsEven,
            > 0 => l10n.deskPartsUnder(Money(left, due.balanceDue.currency).format(languageCode)),
            _ => l10n.deskPartsOver(Money(-left, due.balanceDue.currency).format(languageCode)),
          }, style: textTheme.titleSmall?.copyWith(color: left == 0 ? const Color(0xFF12805C) : AppColors.attention)),
          const SizedBox(height: 16),
          FieldLabel(
            l10n.cashNote,
            child: TextField(
              key: const Key('parts-note'),
              controller: _note,
              enabled: !_saving,
              maxLength: 500,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(helperText: l10n.deskPartsNoteHelp, helperMaxLines: 3, counterText: ''),
            ),
          ),
        ],
      ],
    );
  }
}
