import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/photos/photo_picker.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../data/cash_counts_repository.dart';

/// How much cash leaves [drawer], with what the drawer should hold now, and
/// a warning when that is less. It is allowed: the count then shows short.
class DrawerAmountField extends ConsumerWidget {
  const DrawerAmountField({
    super.key,
    required this.controller,
    required this.drawer,
    required this.enabled,
    required this.onChanged,
    this.error,
  });

  final TextEditingController controller;
  final ExpectedCash drawer;
  final bool enabled;
  final VoidCallback onChanged;
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final typed = DeskPaymentsRepository.typedAmount(controller.text, currency: drawer.expected.currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(
          l10n.payAmountLabel,
          child: TextField(
            key: const Key('cash-amount'),
            controller: controller,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              suffixText: drawer.expected.unit(ref.watch(languageCodeProvider)),
              errorText: error,
              errorMaxLines: 3,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.cashDrawerHolds(drawer.branchName, drawer.expected.format(ref.watch(languageCodeProvider))),
          style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        if (typed != null && typed.amountMinor > drawer.expected.amountMinor)
          Text(
            l10n.cashMoreThanHeld,
            key: const Key('more-than-held'),
            style: textTheme.bodySmall?.copyWith(color: AppColors.attention),
          ),
      ],
    );
  }
}

/// A photo to add to a form, taken now or from the gallery.
class PhotoField extends ConsumerWidget {
  const PhotoField({super.key, required this.label, required this.photo, required this.onChanged, this.error});

  final String label;
  final PickedPhoto? photo;

  /// Null while saving.
  final ValueChanged<PickedPhoto?>? onChanged;
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final picker = ref.watch(photoPickerProvider);

    Future<void> pick(Future<PickedPhoto?> Function() from) async {
      final picked = await from();
      if (picked != null && context.mounted) onChanged?.call(picked);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: textTheme.titleSmall),
        if (photo != null)
          TileLine(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(VoltIcons.checkCircle),
              title: Text(l10n.cashPhotoAdded),
              trailing: IconButton(
                tooltip: l10n.photoRemove,
                onPressed: onChanged == null ? null : () => onChanged!(null),
                icon: const Icon(VoltIcons.close),
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            children: [
              PrimaryButton(
                key: const Key('take-photo'),
                label: l10n.photoTake,
                icon: VoltIcons.camera,
                tone: ButtonTone.quiet,
                compact: true,
                onPressed: onChanged == null ? null : () => pick(picker.take),
              ),
              PrimaryButton(
                key: const Key('choose-photo'),
                label: l10n.photoChoose,
                icon: VoltIcons.photo,
                tone: ButtonTone.quiet,
                compact: true,
                onPressed: onChanged == null ? null : () => pick(picker.choose),
              ),
            ],
          ),
        if (error case final error?) Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.attention)),
      ],
    );
  }
}
