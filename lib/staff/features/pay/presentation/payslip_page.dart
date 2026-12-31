import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/paged_list.dart';
import '../data/pay_repository.dart';
import '../domain/staff_pay.dart';
import 'pay_text.dart';
import 'pay_widgets.dart';

/// One month the staff member was paid for, line by line.
class PayslipPage extends ConsumerWidget {
  const PayslipPage({super.key, required this.payslipId});

  final int payslipId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    Payslip? find(MyPay pay) => pay.payslips.where((payslip) => payslip.id == payslipId).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.payslipTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myPayProvider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: switch (ref.watch(myPayProvider)) {
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(myPayProvider),
              ),
            ],
            AsyncValue(value: final pay?) => switch (find(pay)) {
              final payslip? => [
                Text(payMonthText(payslip.month, languageCode), style: textTheme.titleLarge),
                Text(
                  [
                    payTermsText(l10n, payslip.terms, languageCode),
                    if (payslip.paid case final paid?) paidHowText(l10n, dates, paid),
                  ].join('\n'),
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                AppCard(
                  child: PayLines(
                    lines: payslip.lines,
                    sums: payslip.sums,
                    netLabel: l10n.staffPayPaid,
                    gymAdds: l10n.payslipGymAdds,
                  ),
                ),
                const SizedBox(height: 12),
                Text(l10n.payslipPrint, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
              // Marked paid by mistake, and undone since.
              null => [Text(l10n.payslipGone, style: textTheme.bodyMedium)],
            },
            _ => const [listLoading],
          },
        ),
      ),
    );
  }
}
