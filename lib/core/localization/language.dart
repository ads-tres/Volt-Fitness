import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../design/volt_icons.dart';
import '../design/widgets/controls.dart';
import '../design/widgets/sheet.dart';
import 'l10n.dart';
import 'locale_controller.dart';

/// "አማርኛ" while the app is in English, and "English" while it is in Amharic:
/// one tap switches. For the pages before there is a profile to set it in.
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key, this.onPhoto = false});

  /// White, straight on a photo, rather than in a grey pill.
  final bool onPhoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isAmharic = ref.watch(languageCodeProvider) == 'am';
    final color = onPhoto ? Colors.white : AppColors.ink;
    return Semantics(
      label: l10n.languageSwitchTo,
      button: true,
      excludeSemantics: true,
      child: TextButton(
        key: const Key('language-switch'),
        onPressed: () => unawaited(ref.read(localeControllerProvider.notifier).select(Locale(isAmharic ? 'en' : 'am'))),
        style: TextButton.styleFrom(
          foregroundColor: color,
          backgroundColor: onPhoto ? Colors.transparent : AppColors.press,
          minimumSize: const Size(0, 44),
          padding: onPhoto
              ? const EdgeInsets.symmetric(horizontal: 10)
              : const EdgeInsetsDirectional.only(start: 14, end: 18),
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(VoltIcons.globe, size: 18, color: color),
            const SizedBox(width: 7),
            Text(
              isAmharic ? l10n.languageEnglish : l10n.languageAmharic,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the app is in, for the row that opens [showLanguageSheet].
String languageName(BuildContext context, WidgetRef ref) =>
    ref.watch(languageCodeProvider) == 'am' ? context.l10n.languageAmharic : context.l10n.languageEnglish;

/// English, Amharic, or whatever the phone is in.
Future<void> showLanguageSheet(BuildContext context) =>
    showAppSheet<void>(context, builder: (context) => const _LanguageSheet());

class _LanguageSheet extends ConsumerWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final chosen = ref.watch(localeControllerProvider);

    Widget option(String label, Locale? locale, {bool line = true}) => ChoiceRow(
      title: label,
      selected: chosen?.languageCode == locale?.languageCode,
      line: line,
      onTap: () {
        unawaited(ref.read(localeControllerProvider.notifier).select(locale));
        Navigator.of(context).pop();
      },
    );

    return SheetFrame(
      title: l10n.language,
      children: [
        option(l10n.languageSystem, null),
        option(l10n.languageEnglish, const Locale('en')),
        option(l10n.languageAmharic, const Locale('am'), line: false),
      ],
    );
  }
}
