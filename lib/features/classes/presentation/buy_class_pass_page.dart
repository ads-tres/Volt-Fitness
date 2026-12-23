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
import '../../../l10n/app_localizations.dart';
import '../../payments/data/billing_repository.dart';
import '../../payments/domain/billing.dart';
import '../../payments/presentation/pay_button.dart';
import '../../payments/presentation/plan_price.dart';
import '../data/classes_repository.dart';
import '../domain/classes.dart';

/// "Every class", or "Only Boxing, Spinning".
String passCovers(AppLocalizations l10n, {required bool everyClass, required List<String> classTypes}) =>
    everyClass || classTypes.isEmpty ? l10n.classPassEveryClass : l10n.classPassOnly(classTypes.join(', '));

/// The class passes the gym sells (ADR 0057). Choosing one asks for the
/// branch, then pays through Chapa; the pass starts that day. With
/// [openTypeId], that pass's sheet opens once they load, to buy it again.
class BuyClassPassPage extends ConsumerStatefulWidget {
  const BuyClassPassPage({super.key, this.openTypeId});

  final String? openTypeId;

  @override
  ConsumerState<BuyClassPassPage> createState() => _BuyClassPassPageState();
}

class _BuyClassPassPageState extends ConsumerState<BuyClassPassPage> {
  var _opened = false;

  void _openAsked(ClassPassShop shop) {
    if (_opened || !shop.canBuy) return;
    final type = switch (widget.openTypeId) {
      final id? => shop.type(id),
      null => null,
    };
    if (type == null) return;
    _opened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_showBuySheet(context, type));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final shop = ref.watch(classPassShopProvider);
    if (shop case AsyncData(:final value)) _openAsked(value);

    return SoftBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(classPassShopProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              ScreenHeader(
                leading: HeaderButton(
                  tooltip: l10n.back,
                  // Opened from a notification there may be nothing to go back to.
                  onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.membership),
                  child: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
                ),
                title: l10n.classPassesTitle,
              ),
              const SizedBox(height: 8),
              Text(l10n.classPassShopSubtitle, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              const PromoCodeField(kind: PromoKind.classPasses),
              const SizedBox(height: 12),
              switch (shop) {
                AsyncData(:final value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!value.canBuy) ...[
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Text(l10n.classPassBuyAtDesk, style: textTheme.bodyMedium),
                      ),
                      const SizedBox(height: 14),
                    ],
                    for (final type in value.types)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _TypeCard(key: Key('pass-type-${type.id}'), type: type, canBuy: value.canBuy),
                      ),
                  ],
                ),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(classPassShopProvider),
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

class _TypeCard extends ConsumerWidget {
  const _TypeCard({super.key, required this.type, required this.canBuy});

  final ClassPassType type;
  final bool canBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: canBuy ? () => unawaited(_showBuySheet(context, type)) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(type.name, style: textTheme.titleMedium),
          Text(l10n.classPassSummary(type.classesCount, type.validDays), style: textTheme.bodySmall),
          Text(
            passCovers(l10n, everyClass: type.coversEveryClass, classTypes: type.classTypes),
            style: textTheme.bodySmall,
          ),
          if (type.description case final description?) ...[
            const SizedBox(height: 6),
            Text(description, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: PlanPrice(plan: type.pricing)),
              if (type.pricePerClass case final each? when type.classesCount > 1)
                Flexible(
                  child: Text(
                    l10n.classPassPerClass(each.format(languageCode)),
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

Future<void> _showBuySheet(BuildContext context, ClassPassType type) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
  builder: (context) => _BuySheet(type: type),
);

/// The branch, then pay.
class _BuySheet extends ConsumerStatefulWidget {
  const _BuySheet({required this.type});

  final ClassPassType type;

  @override
  ConsumerState<_BuySheet> createState() => _BuySheetState();
}

class _BuySheetState extends ConsumerState<_BuySheet> {
  late PassBranch? _branch = widget.type.branches.length == 1 ? widget.type.branches.single : null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final type = widget.type;
    final branch = _branch;
    final price = type.pays.format(ref.watch(languageCodeProvider));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(type.name, style: textTheme.headlineSmall),
            Text(l10n.classPassSummary(type.classesCount, type.validDays), style: textTheme.bodyMedium),
            Text(
              passCovers(l10n, everyClass: type.coversEveryClass, classTypes: type.classTypes),
              style: textTheme.bodyMedium,
            ),
            if (type.branches.length > 1) ...[
              const SizedBox(height: 18),
              Text(l10n.trainingPickBranch, style: textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                key: const Key('pass-branches'),
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in type.branches)
                    ChoiceChip(
                      label: Text(option.name),
                      selected: option.id == branch?.id,
                      onSelected: (_) => setState(() => _branch = option),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            if (branch != null)
              PayButton(
                label: l10n.payAmount(price),
                closesSheet: true,
                start: (ref) => ref
                    .read(classesRepositoryProvider)
                    .buyPass(
                      type.id,
                      branchId: branch.id,
                      promoCode: type.discountFromCode ? ref.read(promoCodeProvider) : null,
                    ),
              )
            else
              PrimaryButton(label: l10n.payAmount(price), onPressed: null),
            const SizedBox(height: 12),
            Text(
              l10n.classPassStartsWhenPaid,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: context.brand.primary),
            ),
          ],
        ),
      ),
    );
  }
}
