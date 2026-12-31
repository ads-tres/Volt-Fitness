import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/end_row.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/cancel_with_reason.dart';
import '../../../core/page_bar.dart';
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
      appBar: PageBar(title: l10n.cashSpent),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (expenses.items.isEmpty && !expenses.isLoading && expenses.failure == null)
              EmptyNote(l10n.cashSpentNone),
            for (final expense in expenses.items)
              LineRow(
                key: Key('expense-${expense.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EndRow(
                      start: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(expense.category, style: textTheme.titleSmall),
                          for (final line in [
                            [dates.date(expense.paidOn), ?expense.branchName, ?expense.recordedBy].join(' · '),
                            if (expense.fromDrawer) l10n.cashFromDrawer,
                            if (expense.payee case final payee?) l10n.cashPaidTo(payee),
                            ?expense.note,
                          ])
                            Text(line, style: textTheme.bodySmall),
                          if (expense.voided) StatusText.attention(l10n.cashVoided(expense.voidReason ?? '')),
                        ],
                      ),
                      end: Text(
                        expense.amount.format(languageCode),
                        textAlign: TextAlign.end,
                        style: textTheme.titleSmall?.copyWith(
                          color: expense.voided ? AppColors.textSecondary : null,
                          decoration: expense.voided ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    if (expense.receiptUrl != null || (!expense.voided && !expense.isStaffPay)) ...[
                      const SizedBox(height: 12),
                      PairGrid(
                        children: [
                          if (expense.receiptUrl case final receipt?)
                            PrimaryButton(
                              key: Key('receipt-${expense.id}'),
                              label: l10n.cashViewReceipt,
                              icon: VoltIcons.receipt,
                              tone: ButtonTone.quiet,
                              compact: true,
                              onPressed: () =>
                                  unawaited(launchUrl(Uri.parse(receipt), mode: LaunchMode.externalApplication)),
                            ),
                          if (!expense.voided && !expense.isStaffPay)
                            PrimaryButton(
                              key: Key('void-${expense.id}'),
                              label: l10n.cashVoid,
                              tone: ButtonTone.quiet,
                              compact: true,
                              onPressed: () => _void(context, ref, expense),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ...pagedFooter(context, expenses, notifier.loadMore, notifier.refresh),
          ],
        ),
      ),
    );
  }
}
