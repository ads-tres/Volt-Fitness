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
import '../data/desk_training_repository.dart';
import '../data/trainers_repository.dart';
import '../domain/desk_training.dart';

/// Adds days [trainer] is away, saying first how many sessions that cancels.
/// Answers how many it cancelled, or null when none was added.
Future<int?> showAddTimeOffSheet(BuildContext context, DeskTrainer trainer) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
  builder: (context) => _AddTimeOffSheet(trainer: trainer),
);

/// How many sessions a trainer has booked or asked for from one day to
/// another.
final _sessionsDuringProvider = FutureProvider.autoDispose.family<int, (int, LocalDate, LocalDate)>((ref, key) async {
  final (trainerId, from, to) = key;
  final sessions = await ref.read(deskTrainingRepositoryProvider).sessions(from: from, to: to, trainerId: trainerId);
  return sessions.where((session) => session.canCancel).length;
});

class _AddTimeOffSheet extends ConsumerStatefulWidget {
  const _AddTimeOffSheet({required this.trainer});

  final DeskTrainer trainer;

  @override
  ConsumerState<_AddTimeOffSheet> createState() => _AddTimeOffSheetState();
}

class _AddTimeOffSheetState extends ConsumerState<_AddTimeOffSheet> {
  final _reason = TextEditingController();
  late LocalDate _from = ref.read(todayProvider).addDays(1);
  late LocalDate _to = _from;
  var _adding = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool first}) async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (first ? _from : _to).toDateTime(),
      firstDate: (first ? today : _from).toDateTime(),
      lastDate: today.addDays(365).toDateTime(),
    );
    if (picked == null || !mounted) return;
    final day = LocalDate.of(picked);
    setState(() {
      _error = null;
      if (first) {
        _from = day;
        if (_to.compareTo(day) < 0) _to = day;
      } else {
        _to = day;
      }
    });
  }

  Future<void> _add() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _adding = true;
      _error = null;
    });
    try {
      final cancelled = await ref
          .read(trainersRepositoryProvider)
          .addTimeOff(widget.trainer.id, startsOn: _from, endsOn: _to, reason: _reason.text);
      navigator.pop(cancelled);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _adding = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final count = ref.watch(_sessionsDuringProvider((widget.trainer.id, _from, _to))).value;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.deskTimeOffTitle(widget.trainer.name), style: textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(l10n.deskTimeOffBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            Text(l10n.deskTimeOffFirstDay, style: textTheme.titleSmall),
            const SizedBox(height: 6),
            DayField(
              key: const Key('time-off-from'),
              text: dates.weekdayDate(_from),
              onTap: _adding ? null : () => _pick(first: true),
            ),
            const SizedBox(height: 12),
            Text(l10n.deskTimeOffLastDay, style: textTheme.titleSmall),
            const SizedBox(height: 6),
            DayField(
              key: const Key('time-off-to'),
              text: dates.weekdayDate(_to),
              onTap: _adding ? null : () => _pick(first: false),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('time-off-reason'),
              controller: _reason,
              enabled: !_adding,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.deskTimeOffReason, counterText: ''),
            ),
            if (count != null) ...[
              const SizedBox(height: 12),
              Text(
                l10n.deskTimeOffSessions(count),
                key: const Key('time-off-sessions'),
                style: textTheme.titleSmall?.copyWith(color: count > 0 ? AppColors.danger : null),
              ),
            ],
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              key: const Key('confirm-time-off'),
              label: l10n.deskTimeOffAdd,
              isLoading: _adding,
              onPressed: _adding ? null : _add,
            ),
          ],
        ),
      ),
    );
  }
}
