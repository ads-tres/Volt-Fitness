import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/cancel_with_reason.dart';
import '../../../core/paged_list.dart';
import '../data/drawer_repository.dart';
import '../domain/drawer.dart';

/// Cash the gym spent, the latest first: for receptionists, what they paid
/// from their own drawer. A mistake is voided with a reason; the API
/// refuses a receptionist's once it is in a closed count.
class CashSpentPage extends ConsumerWidget {
  const CashSpentPage({super.key});

  Future<void> _void(BuildContext context, WidgetRef ref, CashExpense expense) async {
    final l10n = context.l10n;
    final voided = await askToCancel(
      context,
      name: 'void-expense',
      title: l10n.cashVoidTitle,
      body: l10n.cashVoidBody,
      confirmLabel: l10n.cashVoid,
      reasonLabel: l10n.cashVoidReason,
      cancel: (reason) => ref.read(drawerRepositoryProvider).voidExpense(expense.id, reason: reason),
    );
    if (!voided || !context.mounted) return;
    reloadCash(ref.invalidate);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.cashVoidDone)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final expenses = ref.watch(cashExpensesProvider);
    final notifier = ref.read(cashExpensesProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.cashSpent)),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (expenses.items.isEmpty && !expenses.isLoading && expenses.failure == null)
              Text(l10n.cashSpentNone, style: textTheme.bodyMedium),
            for (final expense in expenses.items)
              Column(
                key: Key('expense-${expense.id}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(expense.category),
                    subtitle: Text(
                      [
                        [dates.date(expense.paidOn), ?expense.branchName, ?expense.recordedBy].join(' · '),
                        if (expense.fromDrawer) l10n.cashFromDrawer,
                        if (expense.payee case final payee?) l10n.cashPaidTo(payee),
                        ?expense.note,
                        if (expense.voided) l10n.cashVoided(expense.voidReason ?? ''),
                      ].join('\n'),
                    ),
                    trailing: Text(
                      expense.amount.format(languageCode),
                      style: textTheme.titleSmall?.copyWith(
                        color: expense.voided ? AppColors.textSecondary : null,
                        decoration: expense.voided ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (expense.receiptUrl case final receipt?)
                        TextButton.icon(
                          key: Key('receipt-${expense.id}'),
                          onPressed: () =>
                              unawaited(launchUrl(Uri.parse(receipt), mode: LaunchMode.externalApplication)),
                          icon: const Icon(Icons.receipt_long_rounded, size: 18),
                          label: Text(l10n.cashViewReceipt),
                        ),
                      if (!expense.voided && !expense.isStaffPay)
                        TextButton.icon(
                          key: Key('void-${expense.id}'),
                          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                          onPressed: () => _void(context, ref, expense),
                          icon: const Icon(Icons.block_rounded, size: 18),
                          label: Text(l10n.cashVoid),
                        ),
                    ],
                  ),
                  const Divider(height: 16, color: AppColors.line),
                ],
              ),
            ...pagedFooter(context, expenses, notifier.loadMore, notifier.refresh),
          ],
        ),
      ),
    );
  }
}
