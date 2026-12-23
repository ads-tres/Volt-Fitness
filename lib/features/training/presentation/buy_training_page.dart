import 'dart:async';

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
import '../../../core/localization/locale_controller.dart';
import '../../payments/data/billing_repository.dart';
import '../../payments/domain/billing.dart';
import '../../payments/presentation/pay_button.dart';
import '../../payments/presentation/plan_price.dart';
import '../data/training_repository.dart';
import '../domain/training.dart';

/// What training the gym sells (ADR 0053). Choosing one asks for the branch
/// and the trainer, then pays through Chapa; the training starts that day.
class BuyTrainingPage extends ConsumerWidget {
  const BuyTrainingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final shop = ref.watch(trainingShopProvider);

    return SoftBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(trainingShopProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              ScreenHeader(
                leading: HeaderButton(
                  tooltip: l10n.back,
                  onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.membership),
                  child: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
                ),
                title: l10n.trainingTitle,
              ),
              const SizedBox(height: 8),
              Text(l10n.trainingShopSubtitle, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              const PromoCodeField(kind: PromoKind.training),
              const SizedBox(height: 12),
              switch (shop) {
                AsyncData(:final value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!value.canBuy) ...[
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Text(l10n.trainingBuyAtDesk, style: textTheme.bodyMedium),
                      ),
                      const SizedBox(height: 14),
                    ],
                    for (final package in value.packages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _PackageCard(package: package, canBuy: value.canBuy),
                      ),
                  ],
                ),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(trainingShopProvider),
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _PackageCard extends ConsumerWidget {
  const _PackageCard({required this.package, required this.canBuy});

  final TrainingPackage package;
  final bool canBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: canBuy ? () => unawaited(_showBuySheet(context, package)) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(package.name, style: textTheme.titleMedium),
          Text(l10n.trainingPackageSummary(package.sessionsCount, package.validDays), style: textTheme.bodySmall),
          if (package.description case final description?) ...[
            const SizedBox(height: 6),
            Text(description, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: PlanPrice(plan: package.pricing)),
              if (package.pricePerSession case final each?)
                Flexible(
                  child: Text(
                    l10n.trainingPerSession(each.format(languageCode)),
                    textAlign: TextAlign.end,
                    style: textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _showBuySheet(BuildContext context, TrainingPackage package) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
  builder: (context) => _BuySheet(package: package),
);

/// The branch and the trainer, then pay.
class _BuySheet extends ConsumerStatefulWidget {
  const _BuySheet({required this.package});

  final TrainingPackage package;

  @override
  ConsumerState<_BuySheet> createState() => _BuySheetState();
}

class _BuySheetState extends ConsumerState<_BuySheet> {
  late TrainingBranch? _branch = widget.package.branches.firstOrNull;
  late Trainer? _trainer = _branch?.trainers.length == 1 ? _branch!.trainers.single : null;

  void _chooseBranch(TrainingBranch branch) => setState(() {
    _branch = branch;
    _trainer = branch.trainers.length == 1 ? branch.trainers.single : null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final package = widget.package;
    final branch = _branch;
    final trainer = _trainer;
    final price = package.pays.format(ref.watch(languageCodeProvider));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(package.name, style: textTheme.headlineSmall),
            Text(l10n.trainingPackageSummary(package.sessionsCount, package.validDays), style: textTheme.bodyMedium),
            if (package.branches.length > 1) ...[
              const SizedBox(height: 18),
              Text(l10n.trainingPickBranch, style: textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in package.branches)
                    ChoiceChip(
                      label: Text(option.name),
                      selected: option.id == branch?.id,
                      onSelected: (_) => _chooseBranch(option),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            Text(l10n.trainingPickTrainer, style: textTheme.titleSmall),
            const SizedBox(height: 8),
            if (branch == null || branch.trainers.isEmpty)
              Text(l10n.trainingNoTrainers, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary))
            else
              Wrap(
                key: const Key('trainers'),
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in branch.trainers)
                    ChoiceChip(
                      label: Text(option.name),
                      selected: option.id == trainer?.id,
                      onSelected: (_) => setState(() => _trainer = option),
                    ),
                ],
              ),
            const SizedBox(height: 22),
            if (branch != null && trainer != null)
              PayButton(
                label: l10n.payAmount(price),
                closesSheet: true,
                start: (ref) => ref
                    .read(trainingRepositoryProvider)
                    .buy(
                      package.id,
                      branchId: branch.id,
                      trainerId: trainer.id,
                      promoCode: package.discountFromCode ? ref.read(promoCodeProvider) : null,
                    ),
              )
            else
              PrimaryButton(label: l10n.payAmount(price), onPressed: null),
            const SizedBox(height: 12),
            Text(
              l10n.trainingStartsWhenPaid,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: context.brand.primary),
            ),
          ],
        ),
      ),
    );
  }
}
