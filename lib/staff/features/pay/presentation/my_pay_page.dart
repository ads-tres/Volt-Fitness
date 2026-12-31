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
import '../../../../core/time/date_text.dart';
import '../../../app/staff_routes.dart';
import '../../../core/paged_list.dart';
import '../../scan/presentation/check_in_result.dart';
import '../../shifts/presentation/answer_dialog.dart';
import '../data/pay_repository.dart';
import '../domain/staff_pay.dart';
import 'enter_account_sheet.dart';
import 'pay_text.dart';
import 'pay_widgets.dart';

/// The staff member's own pay: the bank account it goes to, what is left of
/// their advances, and each month they were paid for with its payslip.
class MyPayPage extends ConsumerWidget {
  const MyPayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myPayTitle)),
      body: RefreshIndicator(
        onRefresh: () =>
            Future.wait([ref.refresh(myPayProvider.future), ref.refresh(myPayAccountsProvider.future)])
                .then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            const _BankAccount(),
            const SizedBox(height: 20),
            ...switch (ref.watch(myPayProvider)) {
              AsyncError(:final error) => [
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(myPayProvider),
                ),
              ],
              AsyncValue(value: final pay?) => [
                if (pay.advanceLeft case final left?) ...[
                  Text(
                    l10n.myPayAdvanceLeft(left.format(languageCode)),
                    key: const Key('advance-left'),
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                ],
                Text(l10n.myPayMonths, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                if (pay.payslips.isEmpty) Text(l10n.myPayNone, style: textTheme.bodyMedium),
                for (final payslip in pay.payslips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      key: Key('payslip-${payslip.id}'),
                      onTap: () => unawaited(context.push(StaffRoutes.payslip(payslip.id))),
                      child: PayRow(
                        label: payMonthText(payslip.month, languageCode),
                        amount: payslip.sums.net.format(languageCode),
                        under: [if (payslip.paid case final paid?) paidHowText(l10n, dates, paid)],
                        isTotal: true,
                      ),
                    ),
                  ),
              ],
              _ => const [listLoading],
            },
          ],
        ),
      ),
    );
  }
}

/// The account their pay goes to, one that waits for an owner, and why the
/// last one was refused.
class _BankAccount extends ConsumerWidget {
  const _BankAccount();

  void _say(BuildContext context, String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _enter(BuildContext context, List<Bank> banks, {required bool isOwner}) async {
    if (!await showEnterAccountSheet(context, banks) || !context.mounted) return;
    _say(context, isOwner ? context.l10n.editMemberSaved : context.l10n.payAccountSaved);
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, PayAccount account) async {
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context, listen: false);
    final pay = ref.read(payRepositoryProvider);
    final removed = await askToAnswer(
      context,
      name: 'remove-account',
      title: l10n.payAccountRemoveTitle,
      body: [payAccountText(l10n, account), l10n.payAccountRemoveBody],
      confirmLabel: l10n.payAccountRemove,
      isRefusal: true,
      answer: (_) async {
        try {
          await pay.removeAccount();
        } on NotFoundFailure {
          // An owner removed it meanwhile.
        } on Failure {
          reloadPayAccounts(container.invalidate);
          rethrow;
        }
        reloadPayAccounts(container.invalidate);
      },
    );
    if (removed && context.mounted) _say(context, l10n.payAccountRemoved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final rights = ref.watch(payRightsProvider);
    final accounts = ref.watch(myPayAccountsProvider);
    if (accounts case AsyncError(:final error)) {
      return LoadFailedCard(
        failure: error is Failure ? error : const UnexpectedFailure(),
        onRetry: () => ref.invalidate(myPayAccountsProvider),
      );
    }
    final mine = accounts.value;
    if (mine == null) return listLoading;
    // The API takes away the one in use first.
    final toRemove = mine.inUse ?? mine.waiting;
    Widget account(String key, String title, PayAccount? account, {Color? color}) => Padding(
      key: Key(key),
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleSmall?.copyWith(color: color ?? AppColors.textSecondary)),
          if (account == null)
            Text(l10n.payAccountNone, style: textTheme.bodyMedium)
          else
            PayAccountLines(account: account),
        ],
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.payAccountTitle, style: textTheme.titleMedium),
          Text(l10n.payAccountBody, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          account('account-in-use', l10n.payAccountInUse, mine.inUse),
          if (mine.waiting case final waiting?)
            account('account-waiting', l10n.payAccountWaiting, waiting, color: offlineColor),
          if (mine.refused case final refused?)
            account(
              'account-refused',
              switch (refused.refuseReason) {
                final reason? => l10n.payAccountRefusedFor(reason),
                null => l10n.requestRefused,
              },
              refused,
              color: AppColors.danger,
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              if (rights.mayEnterAccount)
                TextButton.icon(
                  key: const Key('enter-account'),
                  onPressed: () => _enter(context, mine.banks, isOwner: rights.isOwner),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: Text(toRemove == null ? l10n.payAccountEnter : l10n.payAccountChange),
                ),
              if (toRemove != null)
                TextButton.icon(
                  key: const Key('remove-account'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () => _remove(context, ref, toRemove),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(l10n.payAccountRemove),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
