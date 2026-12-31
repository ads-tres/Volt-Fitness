import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/day_field.dart';
import '../../../core/paged_list.dart';
import '../../../core/sale_price.dart';
import '../../desk/data/new_member_repository.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../data/desk_training_repository.dart';
import '../data/trainers_repository.dart';
import '../domain/desk_training.dart';

/// Sells [member] training with a trainer of the desk's branch, then opens
/// the payment sheet for what is due on it. [onChanged] runs once it is
/// sold, and again once it is paid.
Future<void> showSellTrainingSheet(BuildContext context, PayingMember member, {VoidCallback? onChanged}) async {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  final sold = await showModalBottomSheet<DeskTraining>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => _SellTrainingSheet(member: member),
  );
  if (sold == null) return;
  onChanged?.call();
  if (!context.mounted) return;
  final container = ProviderScope.containerOf(context, listen: false);
  final dates = container.read(dateTextProvider);
  final price = sold.money?.price;
  final done = context.l10n.sellDone(
    '${sold.name} (${context.l10n.deskWithTrainer(sold.trainerName)})',
    member.name,
    dates.date(sold.startsOn),
    dates.date(sold.endsOn),
    price == null ? '' : price.format(container.read(languageCodeProvider)),
  );
  if (sold.owes) {
    // The payment sheet says it was sold, and takes what is due.
    await showTakePaymentSheet(
      context,
      member,
      onPaid: () => onChanged?.call(),
      payFor: (DueKind.training, sold.id),
      note: done,
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
  }
}

class _SellTrainingSheet extends ConsumerStatefulWidget {
  const _SellTrainingSheet({required this.member});

  final PayingMember member;

  @override
  ConsumerState<_SellTrainingSheet> createState() => _SellTrainingSheetState();
}

class _SellTrainingSheetState extends ConsumerState<_SellTrainingSheet> {
  final _price = SalePriceEntry();
  int? _packageId;
  int? _trainerId;

  /// Null is today.
  LocalDate? _startsOn;
  var _selling = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _clearErrors() {
    _fieldErrors = const {};
    _error = null;
  }

  Future<void> _pickDay() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (_startsOn ?? today).toDateTime(),
      firstDate: today.toDateTime(),
      lastDate: today.addDays(365).toDateTime(),
    );
    if (picked == null || !mounted) return;
    final day = LocalDate.of(picked);
    setState(() {
      _startsOn = day == today ? null : day;
      _clearErrors();
    });
  }

  Future<void> _sell(DeskTrainingPackage package, DeskTrainer trainer) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _selling = true;
      _clearErrors();
    });
    try {
      final sold = await ref
          .read(deskTrainingRepositoryProvider)
          .sell(
            widget.member.id,
            package.id,
            trainerId: trainer.id,
            startsOn: _startsOn,
            promoCode: _price.promoCode.text,
            discount: _price.discount.text,
            discountReason: _price.discountReason.text,
          );
      navigator.pop(sold);
    } on Failure catch (failure) {
      if (!mounted) return;
      final fields = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
      setState(() {
        _selling = false;
        _fieldErrors = fields;
        // The price's refusals show under their own fields.
        _error = fields.keys.any(SalePriceEntry.fields.contains) ? null : refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final packages = ref.watch(deskTrainingPackagesProvider);
    final trainers = ref.watch(deskTrainersProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.deskSellTrainingTitle(widget.member.name), style: textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(l10n.deskSellTrainingBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              ...switch ((packages, trainers)) {
                (AsyncData(value: []), _) => [
                  const SizedBox(height: 16),
                  Text(l10n.deskNoTrainingPackages, style: textTheme.bodyMedium),
                ],
                (AsyncData(value: final packages), AsyncData(value: final trainers)) => _choices(packages, trainers),
                (AsyncError(:final error), _) || (_, AsyncError(:final error)) => [
                  const SizedBox(height: 16),
                  LoadFailedCard(
                    failure: error is Failure ? error : const UnexpectedFailure(),
                    onRetry: () => ref
                      ..invalidate(deskTrainingPackagesProvider)
                      ..invalidate(deskTrainersProvider),
                  ),
                ],
                _ => const [listLoading],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _choices(List<DeskTrainingPackage> packages, List<DeskTrainer> trainers) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final roles = ref.watch(deskRolesProvider);
    final package = packages.where((package) => package.id == _packageId).firstOrNull ?? packages.first;
    // With one trainer there is nothing to choose.
    final trainer =
        trainers.where((trainer) => trainer.id == _trainerId).firstOrNull ??
        (trainers.length == 1 ? trainers.single : null);
    final price = package.price.format(languageCode);
    final faint = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    return [
      SaleSection(
        icon: Icons.fitness_center_rounded,
        title: l10n.deskTrainingPackage,
        children: [
          for (final each in packages)
            SaleChoice(
              key: Key('training-package-${each.id}'),
              name: each.name,
              details: [
                l10n.trainingPackageSummary(each.sessionsCount, each.validDays),
                if (each.pricePerSession case final money?) l10n.trainingPerSession(money.format(languageCode)),
              ].join('\n'),
              price: each.price,
              selected: each == package,
              onTap: _selling
                  ? null
                  : () => setState(() {
                      _packageId = each.id;
                      _clearErrors();
                    }),
            ),
        ],
      ),
      SaleSection(
        icon: Icons.person_rounded,
        title: l10n.trainingPickTrainer,
        children: [
          if (trainers.isEmpty) Text(l10n.trainingNoTrainers, style: textTheme.bodyMedium),
          if (trainers.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final each in trainers)
                  ChoiceChip(
                    key: Key('trainer-${each.id}'),
                    label: Text(each.name),
                    selected: each == trainer,
                    onSelected: _selling
                        ? null
                        : (_) => setState(() {
                            _trainerId = each.id;
                            _clearErrors();
                          }),
                  ),
              ],
            ),
          if (!roles.mayManageTrainers) ...[const SizedBox(height: 6), Text(l10n.deskTrainersKnownHere, style: faint)],
        ],
      ),
      SaleSection(
        icon: Icons.event_rounded,
        title: l10n.sellStarts,
        children: [
          DayField(
            key: const Key('sell-training-starts'),
            text: _startsOn == null ? l10n.today : ref.watch(dateTextProvider).date(_startsOn!),
            hasError: _fieldErrors['starts_on'] != null,
            onTap: _selling ? null : _pickDay,
            clearTooltip: l10n.today,
            onClear: _startsOn == null || _selling ? null : () => setState(() => _startsOn = null),
          ),
        ],
      ),
      if (SalePriceFields.show(ref, mayDiscount: roles.mayCancel))
        SaleSection(
          icon: Icons.sell_rounded,
          title: l10n.sellPrice,
          children: [
            SalePriceFields(
              entry: _price,
              enabled: !_selling,
              // Owners and managers, who also cancel.
              mayDiscount: roles.mayCancel,
              errors: _fieldErrors,
              onChanged: () => setState(_clearErrors),
            ),
          ],
        ),
      const SizedBox(height: 16),
      Text(
        _price.hasDiscount
            ? l10n.sellSummaryDiscount(package.name, widget.member.name, price)
            : l10n.sellSummary(package.name, widget.member.name, price),
        style: textTheme.titleSmall,
      ),
      if (_error case final error?) ...[
        const SizedBox(height: 12),
        Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
      ],
      const SizedBox(height: 20),
      PrimaryButton(
        key: const Key('confirm-sell-training'),
        label: trainer == null ? l10n.deskPickTrainer : l10n.deskSellTraining,
        isLoading: _selling,
        onPressed: _selling || trainer == null ? null : () => _sell(package, trainer),
      ),
    ];
  }
}
