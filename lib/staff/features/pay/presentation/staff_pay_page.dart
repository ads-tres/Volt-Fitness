import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/paged_list.dart';
import '../../scan/presentation/check_in_result.dart';
import '../../shifts/presentation/rota_widgets.dart';
import '../../shifts/presentation/shift_text.dart';
import '../data/pay_repository.dart';
import '../domain/staff_pay.dart';
import 'pay_text.dart';
import 'pay_widgets.dart';

/// What everyone's pay comes to in a month, for owners and accountants: how
/// far each is, what to look at first, and the totals. Opens at [month].
class StaffPayPage extends ConsumerStatefulWidget {
  const StaffPayPage({super.key, this.month});

  final LocalDate? month;

  @override
  ConsumerState<StaffPayPage> createState() => _StaffPayPageState();
}

class _StaffPayPageState extends ConsumerState<StaffPayPage> {
  /// Its first day.
  late LocalDate _month = _firstOf(widget.month ?? ref.read(todayProvider));

  /// Null is every branch.
  int? _branchId;

  /// Null is any.
  PayStatus? _status;

  static LocalDate _firstOf(LocalDate day) => LocalDate(day.year, day.month, 1);

  void _go(int months) => setState(() => _month = LocalDate.of(DateTime(_month.year, _month.month + months)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final isOwner = ref.watch(payRightsProvider).isOwner;
    final provider = monthOfPayProvider((month: _month, branchId: _branchId, status: _status));
    final isThisMonth = _month.compareTo(_firstOf(ref.watch(todayProvider))) >= 0;
    // An extra to the month: failing to load, it is only not shown.
    final toConfirm = isOwner ? ref.watch(accountsToConfirmProvider).value?.length ?? 0 : 0;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.staffPayTitle)),
      body: RefreshIndicator(
        onRefresh: () {
          if (isOwner) ref.invalidate(accountsToConfirmProvider);
          return ref.refresh(provider.future).then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (toConfirm > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  key: const Key('open-accounts'),
                  onTap: () => unawaited(context.push(StaffRoutes.payAccounts)),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_rounded, color: offlineColor),
                      const SizedBox(width: 12),
                      Expanded(child: Text(l10n.payAccountsWaiting(toConfirm), style: textTheme.titleSmall)),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
            BranchChoice(selected: _branchId, onSelected: (id) => setState(() => _branchId = id)),
            PeriodSwitcher(
              name: 'month',
              text: payMonthText(_month, languageCode),
              beforeTooltip: l10n.hoursMonthBefore,
              afterTooltip: l10n.hoursMonthAfter,
              onBefore: () => _go(-1),
              onAfter: isThisMonth ? null : () => _go(1),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (status, label) in [
                  (null, l10n.cashAll),
                  for (final status in PayStatus.values)
                    if (payStatusText(l10n, status) case (final text, _)) (status, text),
                ])
                  ChoiceChip(
                    key: Key('status-${status?.name ?? 'all'}'),
                    label: Text(label),
                    selected: _status == status,
                    onSelected: (_) => setState(() => _status = status),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ...switch (ref.watch(provider)) {
              AsyncError(:final error) => [
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(provider),
                ),
              ],
              AsyncValue(value: final month?) => [
                if (month.people.isEmpty)
                  Text(_status == null ? l10n.staffPayNobody : l10n.staffPayNobodyWith, style: textTheme.bodyMedium)
                else ...[
                  _totals(month, languageCode),
                  const SizedBox(height: 14),
                  for (final pay in month.people) _person(pay, languageCode),
                ],
                // Of no status, so only beside everyone.
                if (_status == null && month.notSet.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(l10n.staffPayNotSet, style: textTheme.titleSmall?.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(
                    month.notSet.map((person) => person.name).join(', '),
                    key: const Key('not-set'),
                    style: textTheme.bodyMedium,
                  ),
                  Text(l10n.staffPayNotSetHelp, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                ],
              ],
              _ => const [listLoading],
            },
          ],
        ),
      ),
    );
  }

  Widget _totals(MonthOfPay month, String languageCode) {
    final l10n = context.l10n;
    final all = month.people.length;
    final (approved, paid) = (month.count({PayStatus.approved, PayStatus.paid}), month.count({PayStatus.paid}));
    return AppCard(
      key: const Key('totals'),
      child: Column(
        children: [
          PayRow(label: l10n.staffPayPeople, amount: '$all'),
          if (_status == null) ...[
            PayRow(label: l10n.staffPayApproved, amount: l10n.staffPayApprovedOf(approved, all)),
            PayRow(label: l10n.staffPayPaid, amount: l10n.staffPayApprovedOf(paid, all)),
          ],
          PayRow(label: l10n.staffPayEarned, amount: month.sums.earned.format(languageCode)),
          PayRow(label: l10n.staffPayDeductions, amount: month.sums.takenOff.format(languageCode)),
          for (final (label, amount) in [
            (l10n.staffPayIncomeTax, month.incomeTax),
            (l10n.staffPayPension, month.pension),
            (l10n.staffPayGymPension, month.gymPension),
          ])
            if (amount != null) PayRow(label: label, amount: amount.format(languageCode)),
          PayRow(
            label: _status == PayStatus.paid ? l10n.staffPayPaid : l10n.staffPayToPay,
            amount: month.sums.net.format(languageCode),
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _person(PersonPay pay, String languageCode) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final quiet = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    // Once approved its amounts are fixed, so there is nothing to look at.
    final toLookAt = pay.status.isOpen ? payToLookAt(l10n, pay, languageCode) : const <String>[];
    return Padding(
      key: Key('pay-${pay.person.id}'),
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => unawaited(context.push(StaffRoutes.personPay(pay.person.id, monthText(_month)))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pay.person.name, style: textTheme.titleMedium),
                  Text(
                    [
                      staffRoleName(l10n, pay.person.role),
                      if (pay.isArchived) l10n.hoursArchived,
                      payTermsText(l10n, pay.terms, languageCode),
                    ].join(' · '),
                    style: quiet,
                  ),
                  const SizedBox(height: 4),
                  PayStatusText(status: pay.status),
                  if (toLookAt.isNotEmpty)
                    Text(toLookAt.join(' · '), style: textTheme.bodySmall?.copyWith(color: offlineColor)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(pay.sums.net.format(languageCode), style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
