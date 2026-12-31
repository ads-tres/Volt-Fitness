import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/widgets/controls.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/design/widgets/sheet.dart';

String calendarName(AppLocalizations l10n, CalendarSystem calendar) => switch (calendar) {
  CalendarSystem.gregorian => l10n.calendarGregorian,
  CalendarSystem.ethiopian => l10n.calendarEthiopian,
  CalendarSystem.both => l10n.calendarBoth,
};

/// Picks how dates read, showing today's date in each option.
Future<void> showCalendarSheet(BuildContext context) =>
    showAppSheet<void>(context, builder: (context) => const _CalendarSheet());

class _CalendarSheet extends ConsumerWidget {
  const _CalendarSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final chosen = ref.watch(calendarControllerProvider);
    final languageCode = ref.watch(languageCodeProvider);
    final today = ref.watch(todayProvider);

    Widget option(String label, CalendarSystem? value, CalendarSystem shown, {bool line = true}) => ChoiceRow(
      title: label,
      subtitle: DateText(languageCode: languageCode, calendar: shown).date(today),
      selected: chosen == value,
      line: line,
      onTap: () {
        ref.read(calendarControllerProvider.notifier).select(value);
        Navigator.of(context).pop();
      },
    );

    final automatic = languageCode == 'am' ? CalendarSystem.ethiopian : CalendarSystem.gregorian;
    return SheetFrame(
      title: l10n.calendar,
      children: [
        option(l10n.calendarAuto, null, automatic),
        option(l10n.calendarGregorian, CalendarSystem.gregorian, CalendarSystem.gregorian),
        option(l10n.calendarEthiopian, CalendarSystem.ethiopian, CalendarSystem.ethiopian),
        option(l10n.calendarBoth, CalendarSystem.both, CalendarSystem.both, line: false),
      ],
    );
  }
}
