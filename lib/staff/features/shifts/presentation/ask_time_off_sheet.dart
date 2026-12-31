import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/day_field.dart';
import '../../../core/form_sheet.dart';
import '../data/requests_repository.dart';
import '../data/rota_repository.dart';
import '../domain/requests.dart';
import '../domain/shifts.dart';
import 'request_text.dart';

/// Asks an owner or manager for time off. Answers the request once asked, or
/// null.
Future<LeaveRequest?> showAskTimeOffSheet(BuildContext context) =>
    showFormSheet<LeaveRequest>(context, const _TimeOffSheet());

/// Gives [person] days off from [from] on, which owners and managers do
/// without asking. True once given.
Future<bool> showGiveTimeOffSheet(
  BuildContext context,
  ShiftPerson person, {
  required LocalDate from,
  required bool mayBePast,
}) async =>
    await showFormSheet<bool>(context, _TimeOffSheet(person: person, from: from, mayBePast: mayBePast)) ?? false;

/// One's own time off to ask for, or that of [person] to give.
class _TimeOffSheet extends ConsumerStatefulWidget {
  const _TimeOffSheet({this.person, this.from, this.mayBePast = true});

  final ShiftPerson? person;
  final LocalDate? from;
  final bool mayBePast;

  @override
  ConsumerState<_TimeOffSheet> createState() => _TimeOffSheetState();
}

class _TimeOffSheetState extends ConsumerState<_TimeOffSheet> {
  /// Someone who was sick asks afterwards. A day short of the API's 31, as
  /// the gym's day may not be the phone's.
  static const _daysBack = 30;

  final _reason = TextEditingController();
  LeaveKind? _kind;
  late LocalDate _from = widget.from ?? ref.read(todayProvider);
  late LocalDate _to = _from;
  var _asking = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool first}) async {
    final today = ref.read(todayProvider);
    final mayBePast = widget.person == null ? !ref.read(requestRightsProvider).isTrainer : widget.mayBePast;
    final earliest = mayBePast ? today.addDays(-_daysBack) : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: (first ? _from : _to).toDateTime(),
      firstDate: (first ? earliest : _from).toDateTime(),
      lastDate: (first ? today : _from).addDays(365).toDateTime(),
    );
    if (picked == null || !mounted) return;
    final day = LocalDate.of(picked);
    setState(() {
      _error = null;
      if (first) {
        // Moving the first day keeps how many days it is.
        _to = day.addDays(_from.daysUntil(_to));
        _from = day;
      } else {
        _to = day;
      }
    });
  }

  Future<void> _ask(LeaveKind kind) async {
    final l10n = context.l10n;
    // Closed before the answer came, the lists behind still load again.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _asking = true;
      _error = null;
    });
    try {
      final Object done;
      if (widget.person case final person?) {
        await ref
            .read(rotaRepositoryProvider)
            .addTimeOff(person.id, kind: kind, startsOn: _from, endsOn: _to, reason: _reason.text);
        done = true;
      } else {
        done = await ref
            .read(requestsRepositoryProvider)
            .askForTimeOff(kind: kind, startsOn: _from, endsOn: _to, reason: _reason.text);
      }
      reloadRota(container.invalidate);
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(done);
    } on Failure catch (failure) {
      // It may have been asked although the answer was lost.
      if (failure is NetworkFailure) reloadRota(container.invalidate);
      if (!mounted) return;
      setState(() {
        _asking = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  /// The days they have left in the leave year [_from] is in.
  LeaveBalance? _balance() {
    LeaveBalance? inYearOf(LocalDate? day) => switch (widget.person) {
      final person? =>
        ref
            .watch(everyonesLeaveProvider(day))
            .value
            ?.people
            .where((leave) => leave.person.id == person.id)
            .firstOrNull
            ?.balance,
      null => ref.watch(myLeaveProvider(day)).value,
    };
    final now = inYearOf(null);
    if (now == null || (_from.compareTo(now.startsOn) >= 0 && _from.compareTo(now.endsOn) <= 0)) return now;
    return inYearOf(_from);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final person = widget.person;
    final kind = _kind;
    final balance = _balance();
    return FormSheet(
      name: 'ask-time-off',
      title: person == null ? l10n.timeOffAsk : l10n.deskTimeOffTitle(person.name),
      body: person == null ? l10n.timeOffAskBody : l10n.rotaTimeOffBody(person.name),
      saveLabel: person == null ? l10n.requestAsk : l10n.deskTimeOffAdd,
      isSaving: _asking,
      onSave: kind == null ? null : () => _ask(kind),
      error: _error,
      children: [
        FormChoice<LeaveKind?>(
          title: l10n.timeOffKind,
          options: [for (final kind in LeaveKind.values) (kind, leaveKindName(l10n, kind))],
          selected: kind,
          onSelected: _asking
              ? null
              : (kind) => setState(() {
                  _kind = kind;
                  _error = null;
                }),
        ),
        const SizedBox(height: 6),
        Text(l10n.timeOffKindHelp, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        if (balance != null) ...[
          const SizedBox(height: 6),
          Text(
            l10n.leaveMineLeft(dates.date(balance.endsOn), balance.left, balance.allowed),
            key: const Key('ask-time-off-left'),
            style: textTheme.titleSmall?.copyWith(
              color: kind == LeaveKind.annual && balance.left <= 0 ? AppColors.attention : null,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(l10n.deskTimeOffFirstDay, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        DayField(
          key: const Key('ask-time-off-from'),
          text: dates.weekdayDate(_from),
          onTap: _asking ? null : () => _pick(first: true),
        ),
        const SizedBox(height: 12),
        Text(l10n.deskTimeOffLastDay, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        DayField(
          key: const Key('ask-time-off-to'),
          text: dates.weekdayDate(_to),
          onTap: _asking ? null : () => _pick(first: false),
        ),
        const SizedBox(height: 12),
        FieldLabel(
          l10n.deskTimeOffReason,
          child: TextField(
            key: const Key('ask-time-off-reason'),
            controller: _reason,
            enabled: !_asking,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(helperText: l10n.timeOffReasonSeen, counterText: ''),
          ),
        ),
      ],
    );
  }
}
