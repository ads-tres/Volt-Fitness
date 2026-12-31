import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/paged_list.dart';
import '../../shifts/presentation/answer_dialog.dart';
import '../../shifts/presentation/shift_text.dart';
import '../data/pay_repository.dart';
import '../domain/staff_pay.dart';
import 'pay_text.dart';
import 'pay_widgets.dart';

/// The bank accounts staff entered that wait for an owner, each beside the
/// one pay goes to now, to confirm or refuse.
class PayAccountsPage extends ConsumerStatefulWidget {
  const PayAccountsPage({super.key});

  @override
  ConsumerState<PayAccountsPage> createState() => _PayAccountsPageState();
}

class _PayAccountsPageState extends ConsumerState<PayAccountsPage> {
  Future<void> _answer({
    required String name,
    required String title,
    required List<String> body,
    required String action,
    required String done,
    required Future<void> Function(PayRepository pay, String? reason) send,
    bool isRefusal = false,
  }) async {
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context, listen: false);
    final pay = ref.read(payRepositoryProvider);
    final answered = await askToAnswer(
      context,
      name: name,
      title: title,
      body: body,
      confirmLabel: action,
      isRefusal: isRefusal,
      asksWhy: isRefusal,
      needsNote: isRefusal,
      noteLabel: l10n.timesReason,
      noteHelp: l10n.payAccountRefuseHelp,
      answer: (reason) async {
        // They may have entered another meanwhile, so the list loads again
        // either way.
        try {
          await send(pay, reason);
        } on NotFoundFailure {
          reloadPayAccounts(container.invalidate);
          throw ValidationFailure(
            fieldErrors: {
              'account': [l10n.payAccountChanged],
            },
          );
        } on Failure {
          reloadPayAccounts(container.invalidate);
          rethrow;
        }
        reloadPayAccounts(container.invalidate);
      },
    );
    if (!answered || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
  }

  Future<void> _confirm(AccountToConfirm waiting) {
    final l10n = context.l10n;
    return _answer(
      name: 'account',
      title: l10n.payAccountConfirmTitle(waiting.person.name),
      body: [
        payAccountText(l10n, waiting.account),
        if (waiting.inUse case final now?) l10n.payAccountInstead(payAccountText(l10n, now)),
        l10n.payAccountAsk,
      ],
      action: l10n.deskSessionConfirm,
      done: l10n.payAccountConfirmed(waiting.person.name),
      send: (pay, _) => pay.confirmAccount(waiting.account.id),
    );
  }

  Future<void> _refuse(AccountToConfirm waiting) {
    final l10n = context.l10n;
    return _answer(
      name: 'refusal',
      title: l10n.payAccountRefuseTitle(waiting.person.name),
      body: [payAccountText(l10n, waiting.account), l10n.payAccountRefuseBody],
      action: l10n.requestRefuse,
      done: l10n.payAccountRefusedDone,
      isRefusal: true,
      send: (pay, reason) => pay.refuseAccount(waiting.account.id, reason: reason ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.payAccountsTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(accountsToConfirmProvider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: switch (ref.watch(accountsToConfirmProvider)) {
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(accountsToConfirmProvider),
              ),
            ],
            AsyncValue(value: final waiting?) when waiting.isEmpty => [
              Text(l10n.payAccountsNone, style: textTheme.bodyMedium),
            ],
            AsyncValue(value: final waiting?) => [for (final each in waiting) _card(each)],
            _ => const [listLoading],
          },
        ),
      ),
    );
  }

  Widget _card(AccountToConfirm waiting) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final quiet = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    final account = waiting.account;
    return Padding(
      key: Key('account-${account.id}'),
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(waiting.person.name, style: textTheme.titleMedium),
            Text(staffRoleName(l10n, waiting.person.role), style: quiet),
            const SizedBox(height: 10),
            PayAccountLines(account: account),
            Text(
              payStepText(l10n.payAccountEnteredBy, ref.watch(dateTextProvider), (
                by: account.enteredBy,
                at: account.enteredAt,
              )),
              style: quiet,
            ),
            const SizedBox(height: 10),
            Text(l10n.payAccountNow, style: textTheme.titleSmall?.copyWith(color: AppColors.textSecondary)),
            if (waiting.inUse case final now?)
              PayAccountLines(account: now)
            else
              Text(l10n.payAccountNone, style: textTheme.bodyMedium),
            const SizedBox(height: 10),
            FilledButton(
              key: Key('confirm-${account.id}'),
              onPressed: () => _confirm(waiting),
              child: Text(l10n.deskSessionConfirm),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: Key('refuse-${account.id}'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () => _refuse(waiting),
              child: Text(l10n.requestRefuse),
            ),
          ],
        ),
      ),
    );
  }
}
