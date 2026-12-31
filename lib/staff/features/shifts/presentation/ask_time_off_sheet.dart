import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/day_field.dart';
import '../../../core/form_sheet.dart';
import '../data/requests_repository.dart';
import '../domain/requests.dart';
import 'request_text.dart';

/// Asks an owner or manager for time off. Answers the request once asked, or
/// null.
Future<LeaveRequest?> showAskTimeOffSheet(BuildContext context) =>
    showFormSheet<LeaveRequest>(context, const _AskTimeOffSheet());

class _AskTimeOffSheet extends ConsumerStatefulWidget {
  const _AskTimeOffSheet();

  @override
  ConsumerState<_AskTimeOffSheet> createState() => _AskTimeOffSheetState();
}

class _AskTimeOffSheetState extends ConsumerState<_AskTimeOffSheet> {
  /// Someone who was sick asks afterwards. A day short of the API's 31, as
  /// the gym's day may not be the phone's.
  static const _daysBack = 30;

  final _reason = TextEditingController();
  LeaveKind? _kind;
  late LocalDate _from = ref.read(todayProvider);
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
    final earliest = ref.read(requestRightsProvider).isTrainer ? today : today.addDays(-_daysBack);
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
      final asked = await ref
          .read(requestsRepositoryProvider)
          .askForTimeOff(kind: kind, startsOn: _from, endsOn: _to, reason: _reason.text);
      reloadRequests(container.invalidate);
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(asked);
    } on Failure catch (failure) {
      // It may have been asked although the answer was lost.
      if (failure is NetworkFailure) reloadRequests(container.invalidate);
      if (!mounted) return;
      setState(() {
        _asking = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  /// The days they have left in the leave year [_from] is in.
  LeaveBalance? _balance() {
    final now = ref.watch(myLeaveProvider(null)).value;
    if (now == null || (_from.compareTo(now.startsOn) >= 0 && _from.compareTo(now.endsOn) <= 0)) return now;
    return ref.watch(myLeaveProvider(_from)).value;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final kind = _kind;
    final balance = _balance();
    return FormSheet(
      name: 'ask-time-off',
      title: l10n.timeOffAsk,
      body: l10n.timeOffAskBody,
      saveLabel: l10n.requestAsk,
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
              color: kind == LeaveKind.annual && balance.left <= 0 ? AppColors.danger : null,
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
        TextField(
          key: const Key('ask-time-off-reason'),
          controller: _reason,
          enabled: !_asking,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.deskTimeOffReason,
            helperText: l10n.timeOffReasonSeen,
            counterText: '',
          ),
        ),
      ],
    );
  }
}
