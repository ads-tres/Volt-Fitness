import 'package:flutter/services.dart';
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
import '../../../../core/time/local_date.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/form_sheet.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../data/requests_repository.dart';
import '../domain/requests.dart';
import 'request_text.dart';
import 'shift_text.dart';

/// Everyone's leave in a leave year, for owners and managers: the annual
/// days each person has left, what they took, and setting how many they
/// have. Days already given for later count as taken.
class LeavePage extends ConsumerStatefulWidget {
  const LeavePage({super.key});

  @override
  ConsumerState<LeavePage> createState() => _LeavePageState();
}

class _LeavePageState extends ConsumerState<LeavePage> {
  /// Leave years from the one it is now; the staff panel goes as far.
  static const _yearsBack = -2, _yearsAhead = 1;

  /// A day in the leave year shown. Null is today.
  LocalDate? _day;
  var _yearsAway = 0;

  void _go(int years, LocalDate day) => setState(() {
    _yearsAway += years;
    // This year is looked up as today, so its figures are the ones the
    // rest of the desk has.
    _day = _yearsAway == 0 ? null : day;
  });

  Future<void> _set(PersonLeave leave) async {
    final saved = await showFormSheet<bool>(context, _SetLeaveSheet(leave: leave));
    if (!(saved ?? false) || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.editMemberSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final rights = ref.watch(requestRightsProvider);
    final provider = everyonesLeaveProvider(_day);
    // Managers don't set their own, nor another manager's.
    bool maySet(String role) => rights.maySetLeave && (rights.isOwner || (role != 'owner' && role != 'manager'));
    return Scaffold(
      appBar: PageBar(title: l10n.leaveTitle),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: switch (ref.watch(provider)) {
            AsyncData(:final value) => [
              Row(
                children: [
                  IconButton(
                    key: const Key('leave-year-before'),
                    tooltip: l10n.leaveYearBefore,
                    onPressed: _yearsAway == _yearsBack ? null : () => _go(-1, value.startsOn.addDays(-1)),
                    icon: const Icon(VoltIcons.back),
                  ),
                  Expanded(
                    child: Text(
                      l10n.leaveYear(dates.date(value.startsOn), dates.date(value.endsOn)),
                      textAlign: TextAlign.center,
                      style: textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    key: const Key('leave-year-after'),
                    tooltip: l10n.leaveYearAfter,
                    onPressed: _yearsAway == _yearsAhead ? null : () => _go(1, value.endsOn.addDays(1)),
                    icon: const Icon(VoltIcons.forward),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (value.people.isEmpty) EmptyNote(l10n.leaveNobody),
              for (final leave in value.people)
                TileLine(
                  child: ListTile(
                    key: Key('leave-${leave.person.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(leave.person.name),
                    subtitle: _Figures(leave: leave),
                    trailing: maySet(leave.person.role)
                        ? IconButton(
                            key: Key('set-leave-${leave.person.id}'),
                            tooltip: l10n.leaveSet,
                            onPressed: () => _set(leave),
                            icon: const Icon(VoltIcons.edit, size: 20),
                          )
                        : null,
                  ),
                ),
            ],
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(provider),
              ),
            ],
            _ => const [listLoading],
          },
        ),
      ),
    );
  }
}

class _Figures extends StatelessWidget {
  const _Figures({required this.leave});

  final PersonLeave leave;

  /// "20 every year, 3 extra", or null for someone with the gym's days.
  String? _whyThatMany(AppLocalizations l10n, LeaveBalance balance) {
    final parts = [
      if (balance.daysAYear case final days?) l10n.leaveEveryYear(days),
      if (balance.extraDays > 0) l10n.leaveExtra(balance.extraDays),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (:person, :balance) = leave;
    final taken = [
      for (final kind in LeaveKind.values)
        if (balance.taken(kind) > 0) '${leaveKindName(l10n, kind)} ${balance.taken(kind)}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(staffRoleName(l10n, person.role)),
        Text(
          l10n.leaveLeft(balance.left, balance.allowed),
          style: TextStyle(color: balance.left < 0 ? AppColors.attention : AppColors.ink, fontWeight: FontWeight.w600),
        ),
        if (_whyThatMany(l10n, balance) case final why?) Text(why),
        if (taken.isNotEmpty) Text(l10n.leaveTaken(taken.join(' · '))),
      ],
    );
  }
}

/// Sets how many annual days one person has: every year, and on top of that
/// in the leave year shown.
class _SetLeaveSheet extends ConsumerStatefulWidget {
  const _SetLeaveSheet({required this.leave});

  final PersonLeave leave;

  @override
  ConsumerState<_SetLeaveSheet> createState() => _SetLeaveSheetState();
}

class _SetLeaveSheetState extends ConsumerState<_SetLeaveSheet> {
  late final _daysAYear = TextEditingController(text: '${widget.leave.balance.daysAYear ?? ''}');
  late final _extra = TextEditingController(text: '${widget.leave.balance.extraDays}');
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _daysAYear.dispose();
    _extra.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(requestsRepositoryProvider)
          .setLeave(
            widget.leave.person.id,
            daysAYear: int.tryParse(_daysAYear.text),
            // Left empty, there are none.
            extraDays: int.tryParse(_extra.text) ?? 0,
            day: widget.leave.balance.startsOn,
          );
      reloadRequests(container.invalidate);
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  Widget _number(String key, TextEditingController controller, String label, String help) => FieldLabel(
    label,
    child: TextField(
      key: Key(key),
      controller: controller,
      enabled: !_saving,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
      decoration: InputDecoration(helperText: help, helperMaxLines: 3),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final balance = widget.leave.balance;
    return FormSheet(
      name: 'leave',
      title: l10n.leaveSetTitle(widget.leave.person.name),
      body: l10n.leaveYear(dates.date(balance.startsOn), dates.date(balance.endsOn)),
      saveLabel: l10n.progressSave,
      isSaving: _saving,
      onSave: _save,
      error: _error,
      children: [
        _number('leave-a-year', _daysAYear, l10n.leaveDaysAYear, l10n.leaveDaysAYearHelp),
        const SizedBox(height: 16),
        _number('leave-extra', _extra, l10n.leaveExtraDays, l10n.leaveExtraDaysHelp),
      ],
    );
  }
}
