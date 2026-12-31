import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/paged_list.dart';
import '../../shifts/data/rota_repository.dart';
import '../../shifts/domain/rota.dart';
import '../../shifts/presentation/shift_text.dart';
import '../data/pay_repository.dart';
import '../domain/staff_pay.dart';
import 'approve_pay_sheet.dart';
import 'mark_paid_sheet.dart';
import 'pay_text.dart';
import 'pay_widgets.dart';

/// One person's pay for a month: what it is made of, what is only suggested
/// and what to look at first. An owner approves it, and once approved an
/// owner or accountant marks it paid. Changing what it is made of is done
/// in the staff panel.
class PersonPayPage extends ConsumerWidget {
  const PersonPayPage({super.key, required this.staffId, required this.month});

  final int staffId;

  /// Its first day.
  final LocalDate month;

  void _say(BuildContext context, String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _approve(BuildContext context, PersonPay pay) async {
    final said = await showApprovePaySheet(context, pay, month);
    if (said != null && context.mounted) _say(context, said);
  }

  Future<void> _markPaid(BuildContext context, PersonPay pay) async {
    final said = await showMarkPaidSheet(context, pay, month);
    if (said != null && context.mounted) _say(context, said);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = personPayProvider((staffId: staffId, month: month));
    final loaded = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(payMonthText(month, ref.watch(languageCodeProvider)))),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: switch (loaded) {
            // They left before the month, or their pay was stopped.
            AsyncError(error: NotFoundFailure()) => [
              Text(l10n.staffPayGone, style: Theme.of(context).textTheme.bodyMedium),
            ],
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(provider),
              ),
            ],
            AsyncValue(value: final inFull?) => _shown(context, ref, inFull),
            _ => const [listLoading],
          },
        ),
      ),
    );
  }

  List<Widget> _shown(BuildContext context, WidgetRef ref, PersonPayInFull inFull) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final quiet = textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final rights = ref.watch(payRightsProvider);
    final pay = inFull.pay;
    final isOpen = pay.status.isOpen;
    // What counts already is among the lines.
    final notCounted = [
      for (final each in inFull.suggestions)
        if (each.isToDecide || each.isLeftOut) each,
    ];
    return [
      Text(pay.person.name, style: textTheme.titleLarge),
      Text(
        [
          staffRoleName(l10n, pay.person.role),
          if (pay.isArchived) l10n.hoursArchived,
          payTermsText(l10n, pay.terms, languageCode),
        ].join(' · '),
        style: quiet,
      ),
      const SizedBox(height: 10),
      PayStatusText(status: pay.status),
      for (final said in [
        if (inFull.sent case final sent? when pay.status == PayStatus.waiting)
          payStepText(l10n.staffPaySentBy, dates, sent),
        if (inFull.approved case final approved?) payStepText(l10n.staffPayApprovedBy, dates, approved),
        if (inFull.agreedInWriting) l10n.staffPayAgreed,
        if (inFull.paid case final paid?) paidHowText(l10n, dates, paid),
      ])
        Text(said, style: quiet),
      if (isOpen) ...[
        const SizedBox(height: 8),
        for (final warning in payWarnings(l10n, pay, languageCode)) PayWarning(text: warning),
        if (pay.clockOutsToCheck > 0 && ref.watch(rotaRightsProvider).sees)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('open-times'),
              onPressed: () => unawaited(
                context.push(
                  StaffRoutes.staffTimes(
                    staffId: pay.person.id,
                    name: pay.person.name,
                    month: month.toIso(),
                    status: TimesFilter.toCheck.apiName,
                  ),
                ),
              ),
              child: Text(l10n.timesTitle),
            ),
          ),
      ],
      const SizedBox(height: 12),
      AppCard(
        child: PayLines(
          lines: inFull.lines,
          sums: pay.sums,
          netLabel: pay.status == PayStatus.paid ? l10n.staffPayPaid : l10n.staffPayToPay,
          gymAdds: l10n.staffPayGymAdds,
        ),
      ),
      if (notCounted.isNotEmpty) ...[
        const SizedBox(height: 18),
        Text(l10n.staffPaySuggested, style: textTheme.titleMedium),
        Text(l10n.staffPaySuggestedHelp, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        AppCard(
          child: Column(
            children: [
              for (final each in notCounted)
                PayRow(
                  key: Key('suggested-${each.kind}'),
                  label: payKindName(l10n, each.kind),
                  amount: each.amount.format(languageCode),
                  under: [
                    ?payLineFrom(
                      l10n,
                      each.kind,
                      each.details,
                      currency: each.amount.currency,
                      languageCode: languageCode,
                    ),
                    if (each.isLeftOut)
                      l10n.staffPayLeftOut
                    else if (each.changedSinceDecided)
                      l10n.staffPayDecideAgain,
                  ],
                ),
            ],
          ),
        ),
      ],
      if (isOpen && rights.isOwner) ...[
        const SizedBox(height: 20),
        if (pay.block case final block?)
          PayWarning(text: payBlockText(l10n, block), color: AppColors.danger)
        else
          PrimaryButton(
            key: const Key('approve-pay'),
            label: l10n.requestApprove,
            onPressed: () => _approve(context, pay),
          ),
      ],
      if (pay.status == PayStatus.approved && rights.seesEveryones) ...[
        const SizedBox(height: 20),
        PrimaryButton(
          key: const Key('mark-paid'),
          label: l10n.staffPayMarkPaid,
          onPressed: () => _markPaid(context, pay),
        ),
      ],
    ];
  }
}
