import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/widgets/controls.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/clock.dart';
import '../../home/data/dashboard_repository.dart';
import '../data/freeze_repository.dart';
import '../domain/membership.dart';

/// Ends [freeze]: "I'm back" once it has started, "Cancel freeze" before.
/// Either asks first.
class EndFreezeButton extends ConsumerStatefulWidget {
  const EndFreezeButton({super.key, required this.membership, required this.freeze, this.compact = false});

  final Membership membership;
  final MembershipFreeze freeze;

  /// Small and quiet, beside the freeze it ends.
  final bool compact;

  @override
  ConsumerState<EndFreezeButton> createState() => _EndFreezeButtonState();
}

class _EndFreezeButtonState extends ConsumerState<EndFreezeButton> {
  bool _ending = false;

  Future<void> _end({required bool started}) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(started ? l10n.freezeBackTitle : l10n.freezeCancelTitle),
        content: Text(started ? l10n.freezeBackBody : l10n.freezeCancelBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.freezeKeep)),
          PrimaryButton(
            compact: true,
            label: started ? l10n.freezeBack : l10n.freezeCancel,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _ending = true);
    try {
      await ref.read(freezeRepositoryProvider).endFreeze(widget.membership.id, widget.freeze.id);
      await ref.read(dashboardProvider.notifier).refresh();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(started ? l10n.freezeEnded : l10n.freezeCancelled)));
    } on Failure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    } finally {
      if (mounted) setState(() => _ending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final started = widget.freeze.hasStarted(ref.watch(todayProvider));
    return PrimaryButton(
      label: started ? (widget.compact ? l10n.freezeBack : l10n.backEarly) : l10n.freezeCancel,
      tone: widget.compact ? ButtonTone.quiet : ButtonTone.second,
      compact: widget.compact,
      isLoading: _ending,
      onPressed: () => _end(started: started),
    );
  }
}
