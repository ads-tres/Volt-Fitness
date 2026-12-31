import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/form_sheet.dart';
import '../../../core/paged_list.dart';
import '../data/requests_repository.dart';
import '../domain/requests.dart';
import '../domain/shifts.dart';
import 'request_text.dart';

/// Asks a colleague to take the staff member's own [shift] or exchange it,
/// or offers it to everyone. True once asked.
Future<bool> showSwapShiftSheet(BuildContext context, StaffShift shift) async =>
    await showFormSheet<bool>(context, _SwapShiftSheet(shift: shift)) ?? false;

enum _How { take, exchange, everyone }

class _SwapShiftSheet extends ConsumerStatefulWidget {
  const _SwapShiftSheet({required this.shift});

  final StaffShift shift;

  @override
  ConsumerState<_SwapShiftSheet> createState() => _SwapShiftSheetState();
}

class _SwapShiftSheetState extends ConsumerState<_SwapShiftSheet> {
  final _note = TextEditingController();
  _How? _how;
  int? _colleagueId;
  int? _backShiftId;
  var _asking = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _ask(Future<void> Function(RequestsRepository requests) ask) async {
    final l10n = context.l10n;
    // Closed before the answer came, the lists behind still load again.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _asking = true;
      _error = null;
    });
    try {
      await ask(ref.read(requestsRepositoryProvider));
      reloadRequests(container.invalidate);
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(true);
    } on Failure catch (failure) {
      // Who could take it may have changed, or it was asked although the
      // answer was lost.
      reloadRequests(container.invalidate);
      if (!mounted) return;
      setState(() {
        _asking = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final provider = swapColleaguesProvider(widget.shift.id);
    final colleagues = ref.watch(provider);
    final (fields, onSave) = switch (colleagues) {
      AsyncData(:final value) => _form(value),
      AsyncError(:final error) => (
        [
          LoadFailedCard(
            failure: error is Failure ? error : const UnexpectedFailure(),
            onRetry: () => ref.invalidate(provider),
          ),
        ],
        null,
      ),
      _ => (const [listLoading], null),
    };
    return FormSheet(
      name: 'swap',
      title: l10n.swapTitle,
      body: l10n.swapBody(
        swapShiftText(dates, (
          day: widget.shift.day,
          startsAt: widget.shift.startsAt,
          endsAt: widget.shift.endsAt,
          branch: widget.shift.branch,
        )),
      ),
      saveLabel: l10n.requestAsk,
      isSaving: _asking,
      onSave: onSave,
      error: _error,
      children: [
        ...fields,
        if (colleagues.hasValue && _waysOf(colleagues.requireValue).isNotEmpty) ...[
          const SizedBox(height: 16),
          FieldLabel(
            l10n.cashNote,
            child: TextField(
              key: const Key('swap-note'),
              controller: _note,
              enabled: !_asking,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              style: textTheme.bodyLarge,
              decoration: InputDecoration(counterText: ''),
            ),
          ),
        ],
      ],
    );
  }

  /// The ways the shift could be swapped now.
  List<_How> _waysOf(List<SwapColleague> colleagues) {
    final canTake = colleagues.any((colleague) => colleague.canTake);
    return [
      if (canTake) _How.take,
      if (colleagues.any((colleague) => colleague.exchanges.isNotEmpty)) _How.exchange,
      if (canTake) _How.everyone,
    ];
  }

  /// The choices, and what asking does once they are made.
  (List<Widget>, VoidCallback?) _form(List<SwapColleague> colleagues) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final faint = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    final ways = _waysOf(colleagues);
    if (ways.isEmpty) {
      return (
        [Text(colleagues.isEmpty ? l10n.swapNoColleagues : l10n.swapNobody, key: const Key('swap-nobody'))],
        null,
      );
    }
    final how = ways.contains(_how) ? _how! : ways.first;
    final able = colleagues
        .where((colleague) => how == _How.exchange ? colleague.exchanges.isNotEmpty : colleague.canTake)
        .toList();
    // The only one is chosen for them.
    final colleague =
        able.where((colleague) => colleague.id == _colleagueId).firstOrNull ?? (able.length == 1 ? able.single : null);
    final exchanges = how == _How.exchange ? colleague?.exchanges ?? const <ShiftExchange>[] : const <ShiftExchange>[];
    final back =
        exchanges.where((exchange) => exchange.id == _backShiftId).firstOrNull ??
        (exchanges.length == 1 ? exchanges.single : null);
    final shiftId = widget.shift.id;
    return (
      [
        FormChoice<_How>(
          title: l10n.swapHow,
          options: [
            for (final way in ways)
              (
                way,
                switch (way) {
                  _How.take => l10n.swapTake,
                  _How.exchange => l10n.swapExchange,
                  _How.everyone => l10n.swapOffer,
                },
              ),
          ],
          selected: how,
          onSelected: _asking
              ? null
              : (how) => setState(() {
                  _how = how;
                  _backShiftId = null;
                  _error = null;
                }),
        ),
        const SizedBox(height: 6),
        if (how == _How.everyone)
          Text(l10n.swapOfferHelp, style: faint)
        else ...[
          const SizedBox(height: 10),
          FormChoice<int?>(
            title: l10n.swapColleague,
            options: [for (final colleague in able) (colleague.id, colleague.name)],
            selected: colleague?.id,
            onSelected: _asking
                ? null
                : (id) => setState(() {
                    _colleagueId = id;
                    _backShiftId = null;
                    _error = null;
                  }),
          ),
          if (how == _How.take) Text(l10n.swapColleagueHelp, style: faint),
        ],
        if (exchanges.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l10n.swapForTheirs, style: textTheme.titleSmall),
          Text(l10n.swapForTheirsHelp, style: faint),
          for (final exchange in exchanges)
            TileLine(
              child: ListTile(
                key: Key('exchange-${exchange.id}'),
                contentPadding: EdgeInsets.zero,
                enabled: !_asking,
                onTap: () => setState(() {
                  _backShiftId = exchange.id;
                  _error = null;
                }),
                leading: Icon(
                  exchange.id == back?.id ? VoltIcons.radioOn : VoltIcons.radioOff,
                  color: exchange.id == back?.id ? AppColors.ink : AppColors.textSecondary,
                ),
                title: Text(swapShiftText(dates, exchange.shift), style: textTheme.bodyMedium),
              ),
            ),
        ],
      ],
      switch (how) {
        _How.everyone => () => _ask((requests) => requests.offerToEveryone(shiftId, note: _note.text)),
        _How.take when colleague != null => () => _ask(
          (requests) => requests.askToSwap(shiftId, colleagueId: colleague.id, note: _note.text),
        ),
        _How.exchange when colleague != null && back != null => () => _ask(
          (requests) => requests.askToSwap(shiftId, colleagueId: colleague.id, backShiftId: back.id, note: _note.text),
        ),
        _ => null,
      },
    );
  }
}
