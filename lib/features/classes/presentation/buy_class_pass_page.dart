import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/sheet.dart';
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

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(classPassShopProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(
                // Opened from a notification there may be nothing to go back to.
                onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.membership),
                title: l10n.classPassesTitle,
              ),
              const SizedBox(height: 14),
              Text(l10n.classPassShopSubtitle, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              const PromoCodeField(kind: PromoKind.classPasses),
              const SizedBox(height: 12),
              switch (shop) {
                AsyncData(:final value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!value.canBuy) ...[
                      NoticeBlock(icon: VoltIcons.info, title: l10n.classPassBuyAtDesk, quiet: true),
                      const SizedBox(height: 14),
                    ],
                    for (final type in value.types)
                      _TypeCard(key: Key('pass-type-${type.id}'), type: type, canBuy: value.canBuy),
                  ],
                ),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(classPassShopProvider),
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

class _TypeCard extends ConsumerWidget {
  const _TypeCard({super.key, required this.type, required this.canBuy});

  final ClassPassType type;
  final bool canBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    return LineRow(
      onTap: canBuy ? () => unawaited(_showBuySheet(context, type)) : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(type.name, style: textTheme.titleSmall),
                const SizedBox(height: 1),
                Text(l10n.classPassSummary(type.classesCount, type.validDays), style: textTheme.bodySmall),
                Text(
                  passCovers(l10n, everyClass: type.coversEveryClass, classTypes: type.classTypes),
                  style: textTheme.bodySmall,
                ),
                if (type.description case final description?) Text(description, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          PlanPrice(
            plan: type.pricing,
            each: switch (type.pricePerClass) {
              final each? when type.classesCount > 1 => l10n.classPassPerClass(each.format(languageCode)),
              _ => null,
            },
          ),
          if (canBuy) ...[const SizedBox(width: 8), const Chevron()],
        ],
      ),
    );
  }
}

Future<void> _showBuySheet(BuildContext context, ClassPassType type) =>
    showAppSheet<void>(context, builder: (context) => _BuySheet(type: type));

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

    return SheetFrame(
      title: type.name,
      body: [
        l10n.classPassSummary(type.classesCount, type.validDays),
        passCovers(l10n, everyClass: type.coversEveryClass, classTypes: type.classTypes),
      ].join('\n'),
      children: [
        if (type.branches.length > 1) ...[
          const SizedBox(height: 18),
          Text(l10n.trainingPickBranch, style: textTheme.labelLarge),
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
        Text(l10n.classPassStartsWhenPaid, textAlign: TextAlign.center, style: textTheme.bodySmall),
      ],
    );
  }
}
