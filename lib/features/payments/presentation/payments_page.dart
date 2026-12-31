import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/end_row.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/agreed_parts.dart';
import '../../../core/money/money.dart';
import '../../../core/tenant/organization.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../classes/data/classes_repository.dart';
import '../../home/data/dashboard_repository.dart';
import '../../training/data/training_repository.dart';
import '../data/billing_repository.dart';
import '../domain/billing.dart';
import 'member_invoice_page.dart';
import 'pay_button.dart';
import 'pay_owed.dart';
import 'plan_price.dart';

/// What the member owes, the plans they can buy, and what they paid.
class PaymentsPage extends ConsumerWidget {
  const PaymentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final outstanding = ref.watch(dashboardProvider).value?.outstanding;
    final invoices = ref.watch(gymShowsProvider(GymFeature.invoices)) ? ref.watch(memberInvoicesProvider) : null;
    final owed = [...?invoices?.value?.where((invoice) => invoice.canPay)];
    final settled = [...?invoices?.value?.where((invoice) => !invoice.canPay)];

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(plansProvider)
              ..invalidate(memberPromoCodesProvider)
              ..invalidate(invoicesProvider)
              ..invalidate(memberInvoicesProvider);
            await ref.read(dashboardProvider.notifier).refresh();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(title: l10n.navPayments),
              const SizedBox(height: 14),
              if (outstanding != null) DueCard(outstanding: outstanding),
              if (owed.isNotEmpty)
                Column(
                  key: const Key('invoices-owed'),
                  children: [for (final invoice in owed) MemberInvoiceDue(invoice: invoice)],
                ),
              if (invoices case AsyncError(:final error))
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(memberInvoicesProvider),
                ),
              const SizedBox(height: 22),
              SectionHeader(l10n.plansTitle, space: 4),
              const _Plans(),
              if (settled.isNotEmpty) ...[
                const SizedBox(height: 28),
                SectionHeader(l10n.invoicesTitle, space: 2),
                Text(l10n.invoicesSubtitle, style: Theme.of(context).textTheme.bodySmall),
                Column(
                  key: const Key('invoices-settled'),
                  children: [for (final invoice in settled) MemberInvoiceRow(invoice: invoice)],
                ),
              ],
              const SizedBox(height: 28),
              SectionHeader(l10n.historyTitle, space: 0),
              switch (ref.watch(invoicesProvider)) {
                AsyncData(value: final list) when list.isEmpty => EmptyNote(l10n.noInvoices),
                AsyncData(:final value) => Column(
                  key: const Key('payment-history'),
                  children: [for (final invoice in value) _InvoiceRow(invoice: invoice)],
                ),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(invoicesProvider),
                ),
                _ => const LoadingNote(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

/// The plans the gym sells, one of them chosen, and paying for it. The
/// member's own plan is chosen first, as most come to renew it.
class _Plans extends ConsumerStatefulWidget {
  const _Plans();

  @override
  ConsumerState<_Plans> createState() => _PlansState();
}

class _PlansState extends ConsumerState<_Plans> {
  String? _chosenId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = ref.watch(languageCodeProvider);
    final myPlan = ref.watch(dashboardProvider).value?.membership?.planName;
    return switch (ref.watch(plansProvider)) {
      AsyncData(value: final plans) when plans.isNotEmpty => () {
        final chosen =
            plans.where((plan) => plan.id == _chosenId).firstOrNull ??
            plans.where((plan) => plan.name == myPlan).firstOrNull ??
            plans.first;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              key: const Key('plans'),
              children: [
                for (final plan in plans)
                  ChoiceRow(
                    title: plan.name,
                    subtitle: l10n.gaugeDays(plan.durationDays),
                    selected: plan.id == chosen.id,
                    trailing: PlanPrice(
                      plan: plan,
                      each: switch (_perDay(plan)) {
                        final perDay? => l10n.perDay(perDay.format(languageCode)),
                        null => null,
                      },
                    ),
                    onTap: () => setState(() => _chosenId = plan.id),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const PromoCodeField(kind: PromoKind.plans),
            const SizedBox(height: 14),
            PayButton(
              label: l10n.payAmount(chosen.pays.format(languageCode)),
              planId: chosen.id,
              promoCode: chosen.discountFromCode ? ref.watch(promoCodeProvider) : null,
              tone: ButtonTone.second,
            ),
            if (ref.watch(gymShowsProvider(GymFeature.onlinePayments))) ...[
              const SizedBox(height: 10),
              Text(
                l10n.securedByChapa,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ],
        );
      }(),
      AsyncData() => EmptyNote(l10n.plansNone),
      AsyncError(:final error) => LoadFailedCard(
        failure: error is Failure ? error : const UnexpectedFailure(),
        onRetry: () => ref.invalidate(plansProvider),
      ),
      _ => const LoadingNote(),
    };
  }

  /// What a day of [plan] comes to, to the nearest birr; null when that says
  /// nothing.
  static Money? _perDay(Plan plan) {
    if (plan.durationDays < 2) return null;
    final perDay = (plan.pays.amountMinor / plan.durationDays / 100).round();
    return perDay < 1 ? null : Money(perDay * 100, plan.pays.currency);
  }
}

/// What the member's plan still owes, with the way to pay it.
class DueCard extends ConsumerWidget {
  const DueCard({super.key, required this.outstanding, this.compact = false});

  final OutstandingInvoice outstanding;

  /// The home screen's one-line version.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final dueOn = outstanding.dueOn;
    if (outstanding.parts case final parts? when !compact) {
      return LineRow(
        padding: const EdgeInsets.only(top: 6, bottom: 20),
        child: PayOwed(
          owed: outstanding.amount,
          parts: parts,
          details: [if (dueOn != null) l10n.dueOn(dates.dayMonth(dueOn)), ?outstanding.number].join(' · '),
          membershipId: outstanding.invoiceId,
        ),
      );
    }
    return DueRow(
      about: dueOn == null ? l10n.paymentDue : l10n.paymentDueOn(dates.dayMonth(dueOn)),
      amount: outstanding.amount,
      small: compact,
      button: PayButton(label: l10n.pay, invoiceId: outstanding.invoiceId, compact: true),
    );
  }
}

/// Something to pay: what for, how much, and the button beside it.
class DueRow extends ConsumerWidget {
  const DueRow({
    super.key,
    required this.about,
    required this.amount,
    required this.button,
    this.late = false,
    this.small = false,
    this.onTap,
  });

  final String about;
  final Money amount;
  final Widget? button;
  final bool late;

  /// Among other rows, rather than at the top of a page.
  final bool small;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    return LineRow(
      padding: small ? const EdgeInsets.symmetric(vertical: 14) : const EdgeInsets.only(top: 6, bottom: 20),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(about, style: textTheme.bodySmall?.copyWith(color: late ? AppColors.attention : null)),
                if (small) ...[
                  const SizedBox(height: 2),
                  Text(amount.format(languageCode), style: textTheme.titleMedium),
                ] else ...[
                  const SizedBox(height: 4),
                  BigAmount(number: amount.number(languageCode), unit: amount.unit(languageCode), small: true),
                ],
              ],
            ),
          ),
          if (button case final button?) ...[const SizedBox(width: 12), button],
        ],
      ),
    );
  }
}

/// The first part to pay of what the member pays in parts, on the home
/// screen: what it is for, when, and paying what is due now.
class NextPartCard extends ConsumerWidget {
  const NextPartCard({super.key, required this.part});

  final NextPart part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final date = ref.watch(dateTextProvider).dayMonth(part.dueOn);
    final late = part.status == PartStatus.late;
    return DueRow(
      about: switch (part.status) {
        PartStatus.late => l10n.whatWasDue(l10n.partLateFor(part.saleName), date),
        PartStatus.dueToday => l10n.whatDueToday(l10n.partNextFor(part.saleName)),
        _ => l10n.whatDueOn(l10n.partNextFor(part.saleName), date),
      },
      amount: part.dueNow,
      late: late,
      small: true,
      button: switch ((part.membershipId, part.trainingId, part.classPassId)) {
        (final membershipId?, _, _) => PayButton(
          label: l10n.pay,
          invoiceId: membershipId,
          pay: PayWhat.dueNow,
          compact: true,
        ),
        (_, final trainingId?, _) => PayButton(
          label: l10n.pay,
          start: (ref) => ref.read(trainingRepositoryProvider).pay(trainingId, pay: PayWhat.dueNow),
          compact: true,
        ),
        (_, _, final passId?) => PayButton(
          label: l10n.pay,
          start: (ref) => ref.read(classesRepositoryProvider).payPass(passId, pay: PayWhat.dueNow),
          compact: true,
        ),
        // Something a newer API sells.
        _ => null,
      },
    );
  }
}

class _InvoiceRow extends ConsumerWidget {
  const _InvoiceRow({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PaidRow(
    title: receiptDescription(context.l10n, invoice),
    subtitle:
        '${ref.watch(dateTextProvider).date(invoice.issuedOn)} · ${context.l10n.receiptNumberTitle(invoice.number)}',
    amount: invoice.total,
    status: InvoiceStatusText(status: invoice.status),
    onTap: () => context.go(AppRoutes.receipt(invoice.id)),
  );
}

/// A payment or an invoice in a list: what for, when, how much and whether
/// it is paid.
class PaidRow extends ConsumerWidget {
  const PaidRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.status,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Money amount;
  final Widget status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return LineRow(
      onTap: onTap,
      child: EndRow(
        start: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(subtitle, style: textTheme.bodySmall),
          ],
        ),
        end: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              amount.format(ref.watch(languageCodeProvider)),
              textAlign: TextAlign.end,
              style: textTheme.titleSmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            const SizedBox(height: 2),
            status,
          ],
        ),
      ),
    );
  }
}

/// What a receipt is for. Money moved between plans says which way it went,
/// so it doesn't read as a payment or a refund.
String receiptDescription(AppLocalizations l10n, Invoice invoice) => switch (invoice.moved) {
  (:final planName, offTheOldPlan: true) => l10n.receiptMovedOff(planName),
  (:final planName, offTheOldPlan: false) => l10n.receiptMovedOnto(planName),
  null => invoice.description,
};

class InvoiceStatusText extends StatelessWidget {
  const InvoiceStatusText({super.key, required this.status, this.icon = false});

  final InvoiceStatus status;

  /// With a check before "Paid", on the receipt itself.
  final bool icon;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (status) {
      InvoiceStatus.paid => StatusText.success(l10n.invoiceStatusPaid, icon: icon ? VoltIcons.check : null),
      InvoiceStatus.open => StatusText.attention(l10n.invoiceStatusOpen),
      InvoiceStatus.voided => StatusText(l10n.invoiceStatusVoid),
      InvoiceStatus.unknown => StatusText(l10n.statusUnknown),
    };
  }
}
