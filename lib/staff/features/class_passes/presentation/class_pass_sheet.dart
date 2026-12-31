import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/agreed_parts_list.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/dial.dart';
import '../../../../core/design/widgets/end_row.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/cancel_with_reason.dart';
import '../../desk/data/new_member_repository.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../payments/presentation/agree_parts_sheet.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../data/desk_class_passes_repository.dart';
import '../domain/desk_class_pass.dart';
import 'sell_class_pass_sheet.dart';
import '../../../../core/design/widgets/sheet.dart';

String deskClassPassStatus(AppLocalizations l10n, DeskClassPassStatus status) => switch (status) {
  DeskClassPassStatus.active => l10n.trainingStatusActive,
  DeskClassPassStatus.usedUp => l10n.trainingStatusUsedUp,
  DeskClassPassStatus.expired => l10n.trainingStatusExpired,
  DeskClassPassStatus.cancelled => l10n.memberStatusCancelled,
  DeskClassPassStatus.unknown => l10n.statusUnknown,
};

/// A member's class pass in a list: its classes left, its last day, and what
/// is owed on it.
class DeskClassPassTile extends ConsumerWidget {
  const DeskClassPassTile({super.key, required this.pass, required this.onTap});

  final DeskClassPass pass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final active = pass.status == DeskClassPassStatus.active;
    final languageCode = ref.watch(languageCodeProvider);
    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 13),
      onTap: onTap,
      child: Row(
        children: [
          Dial(
            size: 52,
            total: pass.classesCount,
            left: active ? pass.classesLeftToBook : 0,
            color: AppColors.ink,
            child: ExcludeSemantics(child: DialNumber('${active ? pass.classesLeftToBook : 0}', size: 17)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: EndRow(
              start: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pass.name, style: textTheme.titleSmall),
                  for (final line in [
                    if (active) l10n.classPassLeftToBook(pass.classesLeftToBook, pass.classesCount),
                    '${dates.date(pass.startsOn)} – ${dates.date(pass.endsOn)}',
                    if (pass.parts case final parts?)
                      ?partsInShort(l10n, dates, languageCode, sale: pass.name, parts: parts),
                  ])
                    Text(line, style: textTheme.bodySmall),
                ],
              ),
              end: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusText(
                    deskClassPassStatus(l10n, pass.status),
                    textAlign: TextAlign.end,
                    color: active ? AppColors.success : AppColors.textSecondary,
                  ),
                  if (pass.balanceDue.amountMinor > 0)
                    StatusText.attention(l10n.deskOwes(pass.balanceDue.format(languageCode)), textAlign: TextAlign.end),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Next { pay, cancelled }

/// One class pass in full. What is owed on it can be paid here, and owners
/// and managers can cancel it. [onChanged] runs after either.
Future<void> showDeskClassPassSheet(BuildContext context, DeskClassPass pass, {required VoidCallback onChanged}) async {
  final l10n = context.l10n;
  final next = await showAppSheet<_Next>(context, builder: (context) => _ClassPassSheet(pass: pass));
  if (next == null) return;
  if (next == _Next.cancelled) onChanged();
  if (!context.mounted) return;
  switch (next) {
    case _Next.pay:
      await showTakePaymentSheet(
        context,
        (id: pass.memberId, name: pass.memberName, phone: pass.memberPhone),
        payFor: (DueKind.classPass, pass.id),
        onPaid: onChanged,
      );
    case _Next.cancelled:
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.deskClassPassCancelled)));
  }
}

class _ClassPassSheet extends ConsumerWidget {
  const _ClassPassSheet({required this.pass});

  final DeskClassPass pass;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final passes = ref.read(deskClassPassesRepositoryProvider);
    final cancelled = await askToCancel(
      context,
      name: 'cancel-pass',
      title: l10n.deskCancelTitle(pass.name),
      body: l10n.deskCancelClassPassBody,
      confirmLabel: l10n.deskCancelClassPass,
      cancel: (reason) => passes.cancel(pass.id, reason: reason),
    );
    if (cancelled) navigator.pop(_Next.cancelled);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);

    Widget row(String label, String value) => DetailRow(label: label, value: value);

    final owes = pass.balanceDue.amountMinor > 0;
    return SheetFrame(
      title: pass.name,
      children: [
        Text('${pass.memberName} · ${deskClassPassStatus(l10n, pass.status)}', style: textTheme.titleSmall),
        if (pass.status == DeskClassPassStatus.active)
          row(l10n.deskClassPassLeft, '${pass.classesLeftToBook} / ${pass.classesCount}'),
        row(l10n.deskClassPassUse, l10n.trainingUsedBooked(pass.classesUsed, pass.classesBooked)),
        row(
          l10n.deskClassPassCovers,
          deskPassCovers(l10n, everyClass: pass.coversEveryClass, classNames: pass.classNames),
        ),
        row(l10n.deskClassPassRuns, '${dates.date(pass.startsOn)} – ${dates.date(pass.endsOn)}'),
        if (pass.branchName case final branch?) row(l10n.invoiceBranch, branch),
        row(l10n.sellPrice, pass.price.format(languageCode)),
        if (pass.discountReason case final reason?) row(l10n.sellDiscount, reason),
        row(l10n.invoicePaidSoFar, pass.amountPaid.format(languageCode)),
        if (owes) row(l10n.invoiceBalanceDue, pass.balanceDue.format(languageCode)),
        if (pass.parts case final parts? when owes) ...[const SizedBox(height: 8), AgreedPartsList(agreed: parts)],
        if (pass.cancelReason case final reason?) row(l10n.deskCancelReason, reason),
        if (owes) ...[
          const SizedBox(height: 20),
          PrimaryButton(label: l10n.deskTakePayment, onPressed: () => Navigator.of(context).pop(_Next.pay)),
        ],
        if (ref.watch(deskRolesProvider).mayCancel && pass.status != DeskClassPassStatus.cancelled) ...[
          const SizedBox(height: 8),
          PrimaryButton(
            key: const Key('cancel-pass'),
            label: l10n.deskCancelClassPass,
            tone: ButtonTone.quiet,
            onPressed: () => _cancel(context, ref),
          ),
        ],
      ],
    );
  }
}
