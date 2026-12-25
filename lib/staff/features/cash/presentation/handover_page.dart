import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/cancel_with_reason.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/drawer_repository.dart';
import '../domain/drawer.dart';
import 'handovers_page.dart';

/// One handover: whoever was handed the cash confirms it, and the giver, an
/// owner or a manager cancels one recorded by mistake.
class HandoverPage extends ConsumerWidget {
  const HandoverPage({super.key, required this.handoverId});

  final int handoverId;

  void _done(BuildContext context, WidgetRef ref, String message) {
    reloadCash(ref.invalidate);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final cancelled = await askToCancel(
      context,
      name: 'cancel-handover',
      title: l10n.cashCancelTitle,
      body: l10n.cashCancelBody,
      confirmLabel: l10n.cashCancelHandover,
      cancel: (reason) => ref.read(drawerRepositoryProvider).cancel(handoverId, reason: reason),
    );
    if (cancelled && context.mounted) _done(context, ref, l10n.cashCancelled);
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref, CashHandover handover) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmDialog(handover: handover),
    );
    if (confirmed == true && context.mounted) _done(context, ref, context.l10n.cashConfirmed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = cashHandoverProvider(handoverId);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.cashHandovers)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: switch (ref.watch(provider)) {
            AsyncData(:final value) => _content(context, ref, value),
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

  List<Widget> _content(BuildContext context, WidgetRef ref, MyHandover mine) {
    final (:handover, :toMe, :fromMe) = mine;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, textAlign: TextAlign.end, style: textTheme.bodyMedium),
          ),
        ],
      ),
    );

    return [
      Text(handover.amount.format(ref.watch(languageCodeProvider)), style: textTheme.headlineSmall),
      Text(handoverStatusName(l10n, handover), key: const Key('handover-status'), style: textTheme.titleSmall),
      const Divider(height: 28, color: AppColors.line),
      row(l10n.cashGivenBy, handover.from.name),
      row(l10n.cashHandedTo, handover.to?.name ?? l10n.cashToTheBank),
      if (handover.bankReference case final reference?) row(l10n.cashBankReference, reference),
      row(l10n.invoiceBranch, handover.branchName),
      row(l10n.cashWhen, handoverMoment(dates, handover.handedAt)),
      if (handover.confirmedAt case final at?) row(l10n.cashConfirmedStatus, handoverMoment(dates, at)),
      if (handover.counted) row(l10n.cashInACount, l10n.cashYes),
      if (handover.note case final note?) row(l10n.cashNote, note),
      if (handover.cancelReason case final reason?) row(l10n.deskCancelReason, reason),
      const SizedBox(height: 16),
      if (toMe && handover.status == HandoverStatus.waiting)
        FilledButton.icon(
          key: const Key('confirm-handover'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _confirm(context, ref, handover),
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(l10n.cashConfirmGotIt),
        ),
      if (handover.slipUrl case final slip?)
        OutlinedButton.icon(
          key: const Key('view-slip'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => unawaited(launchUrl(Uri.parse(slip), mode: LaunchMode.externalApplication)),
          icon: const Icon(Icons.receipt_long_rounded, size: 18),
          label: Text(l10n.cashViewSlip),
        ),
      if (handover.canCancel && (fromMe || ref.watch(deskRolesProvider).mayCancel)) ...[
        const SizedBox(height: 8),
        TextButton.icon(
          key: const Key('cancel-handover'),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => _cancel(context, ref),
          icon: const Icon(Icons.cancel_outlined, size: 18),
          label: Text(l10n.cashCancelHandover),
        ),
      ],
    ];
  }
}

/// Asks once more, as a confirmation can't be taken back. The API's refusal
/// shows here.
class _ConfirmDialog extends ConsumerStatefulWidget {
  const _ConfirmDialog({required this.handover});

  final CashHandover handover;

  @override
  ConsumerState<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends ConsumerState<_ConfirmDialog> {
  var _confirming = false;
  String? _error;

  Future<void> _confirm() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _confirming = true;
      _error = null;
    });
    try {
      await ref.read(drawerRepositoryProvider).confirm(widget.handover.id);
      navigator.pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _confirming = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(
        l10n.cashConfirmTitle(
          widget.handover.amount.format(ref.watch(languageCodeProvider)),
          widget.handover.from.name,
        ),
      ),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.cashConfirmBody),
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Text(error, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: _confirming ? null : () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          key: const Key('confirm-got-it'),
          onPressed: _confirming ? null : _confirm,
          child: Text(l10n.cashConfirmGotIt),
        ),
      ],
    );
  }
}
