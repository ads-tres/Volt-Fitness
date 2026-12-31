import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/desk_session.dart';
import '../../../core/form_sheet.dart';
import '../data/shifts_repository.dart';
import '../domain/shifts.dart';
import 'shift_text.dart';

/// Clocks the staff member in, or out when they are in, with the code the
/// screen at the branch shows, and says when it was.
Future<void> askToClock(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  // Someone may have recorded their time by hand, or a shift come up.
  container.invalidate(clockStatusProvider);
  final done = await showFormSheet<_Clocked>(context, const _ClockSheet());
  if (done == null || !context.mounted) return;
  final l10n = context.l10n;
  final dates = container.read(dateTextProvider);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(switch (done.time) {
          ClockedTime(:final outAt?, :final minutes?) => l10n.clockedOutAt(
            dates.time(outAt),
            durationText(l10n, minutes),
          ),
          final time? when !done.left => l10n.clockedInAt(dates.time(time.inAt)),
          _ => l10n.clockedOut,
        }),
      ),
    );
}

/// What came of the sheet; without a time when the answer was lost on the
/// way and the API only says they are out.
typedef _Clocked = ({bool left, ClockedTime? time});

class _ClockSheet extends ConsumerStatefulWidget {
  const _ClockSheet();

  @override
  ConsumerState<_ClockSheet> createState() => _ClockSheetState();
}

class _ClockSheetState extends ConsumerState<_ClockSheet> {
  /// Never kept: it is only right for a minute.
  final _code = TextEditingController();
  int? _branchId;
  var _isSaving = false;

  /// What was last tried and refused, or not answered: true is clocking out.
  bool? _tried;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// Closes the sheet, once: while it slides away, or after the staff member
  /// closed it themselves, the page under it would go instead.
  void _close(_Clocked done) {
    _tried = null;
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(done);
  }

  Future<void> _save({required bool leaving, required int? branchId}) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final shifts = ref.read(shiftsRepositoryProvider);
    final code = _code.text;
    setState(() {
      _isSaving = true;
      _tried = null;
      _failure = null;
    });
    try {
      final time = leaving ? await shifts.clockOut(code: code) : await shifts.clockIn(branchId: branchId!, code: code);
      _close((left: leaving, time: time));
      // Also when they closed the sheet before the answer came.
      reloadShifts(container.invalidate);
    } on Failure catch (failure) {
      if (!mounted) return;
      _code.clear();
      setState(() {
        _isSaving = false;
        _tried = leaving;
        _failure = failure;
      });
      // It may have gone through with its answer lost on the way, or someone
      // recorded it meanwhile: then the status says so, and that is that.
      ref.invalidate(clockStatusProvider);
    }
  }

  void _onStatus(AsyncValue<ClockStatus?> next) {
    if (next is! AsyncData<ClockStatus?> || next.isLoading || _tried == null || _isSaving) return;
    final status = next.value;
    if (status != null && status.isIn != _tried) {
      final left = _tried!;
      _close((left: left, time: status.clockedIn));
      reloadShifts(ref.invalidate);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(clockStatusProvider, (_, next) => _onStatus(next));
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final status = ref.watch(clockStatusProvider).value ?? const ClockStatus();
    final session = ref.watch(deskSessionProvider);
    final leaving = status.isIn;
    final branchId = _branchId ?? status.branchFor(session is DeskSignedIn ? session.branch?.id : null);
    final branch = leaving
        ? status.clockedIn!.branch
        : status.branches.where((branch) => branch.id == branchId).firstOrNull;
    final refused = switch (_failure) {
      ValidationFailure(:final fieldErrors) => fieldErrors['code']?.first,
      _ => null,
    };
    final maySave = _code.text.length == 4 && (leaving || branch != null);
    void save() => _save(leaving: leaving, branchId: branchId);
    return FormSheet(
      name: 'clock',
      title: leaving ? l10n.clockOut : l10n.clockIn,
      // Whose time it is, on a phone the front desk shares.
      body: [if (session is DeskSignedIn) session.name, clockText(l10n, dates, status)].join(' · '),
      saveLabel: leaving ? l10n.clockOut : l10n.clockIn,
      isSaving: _isSaving,
      onSave: maySave ? save : null,
      error: _failure == null || refused != null ? null : refusalMessage(l10n, _failure!),
      children: [
        if (!leaving && status.branches.length > 1) ...[
          FormChoice<int?>(
            title: l10n.clockBranch,
            options: [for (final branch in status.branches) (branch.id, branch.name)],
            selected: branchId,
            onSelected: _isSaving ? null : (id) => setState(() => _branchId = id),
          ),
          const SizedBox(height: 16),
        ],
        FieldLabel(
          l10n.clockCode,
          child: TextField(
            key: const Key('clock-code'),
            controller: _code,
            enabled: !_isSaving,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
            onSubmitted: (_) {
              if (maySave && !_isSaving) save();
            },
            decoration: InputDecoration(
              helperText: branch == null ? l10n.clockCodeHint : l10n.clockCodeHintAt(branch.name),
              helperMaxLines: 3,
              errorText: refused,
              errorMaxLines: 4,
            ),
          ),
        ),
      ],
    );
  }
}

/// The clock in the desk's top bar, on every tab: green while they are in.
/// Only where they can clock in, or still have to clock out.
class ClockButton extends ConsumerWidget {
  const ClockButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(clockStatusProvider).value;
    if (status == null || !status.canClock) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 10),
      child: RoundButton(
        key: const Key('clock'),
        icon: VoltIcons.clock,
        iconSize: 21,
        // Green while they are in.
        color: status.isIn ? AppColors.success : null,
        tooltip: switch (status.clockedIn) {
          final time? => l10n.clockOutSince(ref.watch(dateTextProvider).time(time.inAt)),
          null => l10n.clockIn,
        },
        onPressed: () => askToClock(context),
      ),
    );
  }
}
