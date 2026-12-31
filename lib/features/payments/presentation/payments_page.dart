import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/language_menu.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/agreed_parts.dart';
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
    final textTheme = Theme.of(context).textTheme;
    final outstanding = ref.watch(dashboardProvider).value?.outstanding;
    final plans = ref.watch(plansProvider);
    final invoices = ref.watch(invoicesProvider);
    final hasInvoices = ref.watch(gymShowsProvider(GymFeature.invoices));
    // Invoices with something owed come first, before the plans.
    final owing = hasInvoices && (ref.watch(memberInvoicesProvider).value?.any((invoice) => invoice.canPay) ?? false);

    return SoftBackground(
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
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              ScreenHeader(title: l10n.navPayments, trailing: const LanguageMenu()),
              const SizedBox(height: 24),
              if (outstanding != null) ...[DueCard(outstanding: outstanding), const SizedBox(height: 28)],
              if (owing) const _MemberInvoices(),
              SectionHeader(l10n.plansTitle),
              const PromoCodeField(kind: PromoKind.plans),
              const SizedBox(height: 10),
              switch (plans) {
                // A row, not a fixed-height list, so cards size to their
                // content at any text size.
                AsyncData(:final value) => SingleChildScrollView(
                  key: const Key('plans'),
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 14,
                    children: [
                      for (final (index, plan) in value.indexed) _PlanCard(plan: plan, photo: planPhoto(index)),
                    ],
                  ),
                ),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(plansProvider),
                ),
                _ => const _Loading(),
              },
              const SizedBox(height: 28),
              if (hasInvoices && !owing) const _MemberInvoices(),
              SectionHeader(l10n.historyTitle),
              switch (invoices) {
                AsyncData(value: final list) when list.isEmpty => AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    l10n.noInvoices,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
                AsyncData(:final value) => Column(
                  children: [
                    for (final invoice in value)
                      Padding(padding: const EdgeInsets.only(bottom: 10), child: _InvoiceRow(invoice: invoice)),
                  ],
                ),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(invoicesProvider),
                ),
                _ => const _Loading(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

/// A bundled gym photo for a plan with no photo of its own.
String planPhoto(int index) => const [
  'assets/photos/onboarding_train.jpg',
  'assets/photos/home_check_in.jpg',
  'assets/photos/onboarding_renew.jpg',
][index % 3];

/// The unpaid invoice, with the way to pay it.
class DueCard extends ConsumerWidget {
  const DueCard({super.key, required this.outstanding, this.compact = false});

  final OutstandingInvoice outstanding;

  /// The home screen's one-line version.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final dueOn = outstanding.dueOn;
    final details = [
      if (dueOn != null) l10n.dueOn(dates.dayMonth(dueOn)),
      if (!compact) ?outstanding.number,
    ].join(' · ');

    if (compact) {
      return AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.receipt_long_rounded, color: AppColors.danger, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.paymentDue, style: textTheme.bodySmall),
                  Text(outstanding.amount.format(languageCode), style: textTheme.titleMedium),
                  if (details.isNotEmpty) Text(details, style: textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            PayButton(label: l10n.pay, invoiceId: outstanding.invoiceId, compact: true),
          ],
        ),
      );
    }
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: PayOwed(
        owed: outstanding.amount,
        parts: outstanding.parts,
        details: details.isEmpty ? null : details,
        membershipId: outstanding.invoiceId,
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
    final textTheme = Theme.of(context).textTheme;
    final date = ref.watch(dateTextProvider).dayMonth(part.dueOn);
    final late = part.status == PartStatus.late;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(late ? l10n.partLateFor(part.saleName) : l10n.partNextFor(part.saleName), style: textTheme.bodySmall),
                Text(part.dueNow.format(ref.watch(languageCodeProvider)), style: textTheme.titleMedium),
                Text(
                  switch (part.status) {
                    PartStatus.late => l10n.partWasDue(date),
                    PartStatus.dueToday => l10n.partDueToday,
                    _ => l10n.dueOn(date),
                  },
                  style: textTheme.bodySmall?.copyWith(color: late ? AppColors.danger : null),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ?switch ((part.membershipId, part.trainingId, part.classPassId)) {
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
        ],
      ),
    );
  }
}

/// A plan as a photo card, like a recipe card: photo, name, length, price.
class _PlanCard extends ConsumerWidget {
  const _PlanCard({required this.plan, required this.photo});

  final Plan plan;
  final String photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: 236,
      child: AppCard(
        padding: const EdgeInsets.all(12),
        onTap: () => showPlanSheet(context, plan: plan, photo: photo),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.control + 2),
              child: _PlanPhoto(plan: plan, photo: photo, height: 150),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan.name, style: textTheme.titleMedium),
                  Text(l10n.gaugeDays(plan.durationDays), style: textTheme.bodySmall),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: PlanPrice(plan: plan)),
                      Icon(Icons.arrow_forward_rounded, color: context.brand.primary),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanPhoto extends StatelessWidget {
  const _PlanPhoto({required this.plan, required this.photo, required this.height});

  final Plan plan;
  final String photo;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bundled = Image.asset(photo, height: height, width: double.infinity, fit: BoxFit.cover);
    return switch (plan.photoUrl) {
      final url? => Image.network(
        url,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => bundled,
      ),
      null => bundled,
    };
  }
}

/// Confirms a plan before paying: what it is, what it costs, who takes the
/// payment.
Future<void> showPlanSheet(BuildContext context, {required Plan plan, required String photo}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
      builder: (context) => _PlanSheet(plan: plan, photo: photo),
    );

class _PlanSheet extends ConsumerWidget {
  const _PlanSheet({required this.plan, required this.photo});

  final Plan plan;
  final String photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final price = plan.pays.format(ref.watch(languageCodeProvider));
    final promoCode = plan.discountFromCode ? ref.watch(promoCodeProvider) : null;
    final paysOnline = ref.watch(gymShowsProvider(GymFeature.onlinePayments));
    return SafeArea(
      // Scrolls on a short phone or with large text.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.card - 4),
              child: _PlanPhoto(plan: plan, photo: photo, height: 170),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.name, style: textTheme.headlineSmall),
                      Text(l10n.gaugeDays(plan.durationDays), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
                PlanPrice(plan: plan),
              ],
            ),
            const SizedBox(height: 12),
            if (paysOnline)
              Text(l10n.confirmPlanBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            PayButton(label: l10n.payAmount(price), planId: plan.id, promoCode: promoCode, closesSheet: true),
            if (paysOnline) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_rounded, size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.securedByChapa,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InvoiceRow extends ConsumerWidget {
  const _InvoiceRow({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.go(AppRoutes.receipt(invoice.id)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: const Color(0xFFF2EEE8), borderRadius: BorderRadius.circular(AppRadii.tile)),
            child: const Icon(Icons.receipt_long_rounded, color: AppColors.ink, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(receiptDescription(context.l10n, invoice), style: textTheme.titleSmall),
                Text('${context.l10n.receiptNumberTitle(invoice.number)} · ${dates.date(invoice.issuedOn)}', style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(invoice.total.format(ref.watch(languageCodeProvider)), style: textTheme.titleSmall),
              const SizedBox(height: 2),
              InvoiceStatusText(status: invoice.status),
            ],
          ),
        ],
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
  const InvoiceStatusText({super.key, required this.status});

  final InvoiceStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, color) = switch (status) {
      InvoiceStatus.paid => (l10n.invoiceStatusPaid, context.brand.primary),
      InvoiceStatus.open => (l10n.invoiceStatusOpen, AppColors.danger),
      InvoiceStatus.voided => (l10n.invoiceStatusVoid, AppColors.textTertiary),
      InvoiceStatus.unknown => (l10n.statusUnknown, AppColors.textTertiary),
    };
    return Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w600));
  }
}

/// The invoices the gym raised (ADR 0071), those still owed on first.
/// Nothing shows while there are none, as for most members.
class _MemberInvoices extends ConsumerWidget {
  const _MemberInvoices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final invoices = ref.watch(memberInvoicesProvider);
    return switch (invoices) {
      AsyncData(value: final list) when list.isEmpty => const SizedBox.shrink(),
      AsyncData(:final value) => Column(
        key: const Key('member-invoices'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(l10n.invoicesTitle),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(l10n.invoicesSubtitle, style: Theme.of(context).textTheme.bodySmall),
          ),
          for (final invoice in [...value.where((invoice) => invoice.canPay), ...value.where((invoice) => !invoice.canPay)])
            Padding(padding: const EdgeInsets.only(bottom: 10), child: MemberInvoiceRow(invoice: invoice)),
          const SizedBox(height: 18),
        ],
      ),
      AsyncError(:final error) => Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child: LoadFailedCard(
          failure: error is Failure ? error : const UnexpectedFailure(),
          onRetry: () => ref.invalidate(memberInvoicesProvider),
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(32),
    child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
  );
}
