import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'tokens.dart';
import 'volt_icons.dart';

/// Light theme only for V1: white pages, thin lines between rows, round
/// buttons and no shadows. Montserrat for Latin text, with Noto Sans
/// Ethiopic underneath for Amharic.
abstract final class AppTheme {
  static const fontFamily = 'Montserrat';
  static const ethiopicFontFamily = 'NotoSansEthiopic';

  // Button, chip and tab text styles replace the ambient one, so each
  // repeats the Ethiopic fallback; without it Amharic labels render as empty
  // boxes.
  static const _text = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: [ethiopicFontFamily],
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
  static final _buttonText = _text.copyWith(fontSize: 16, height: 20 / 16);
  static final _chipText = _text.copyWith(fontSize: 14, height: 18 / 14);

  static const _mainPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 12);

  static ThemeData of(Brand brand) {
    final scheme = ColorScheme.fromSeed(seedColor: brand.primary, dynamicSchemeVariant: DynamicSchemeVariant.fidelity)
        .copyWith(
          primary: brand.primary,
          onPrimary: brand.onPrimary,
          surface: AppColors.page,
          onSurface: AppColors.ink,
          onSurfaceVariant: AppColors.textSecondary,
          outline: AppColors.outline,
          outlineVariant: AppColors.line,
          error: AppColors.attention,
          // Material 3 tints menus and sheets with the seed; keep them white.
          surfaceTint: Colors.transparent,
          surfaceContainerLowest: AppColors.page,
          surfaceContainerLow: AppColors.page,
          surfaceContainer: AppColors.page,
          surfaceContainerHigh: AppColors.page,
          surfaceContainerHighest: AppColors.press,
        );
    final base = ThemeData(
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: const [ethiopicFontFamily],
      scaffoldBackgroundColor: AppColors.page,
      splashFactory: InkSparkle.splashFactory,
    );
    final textTheme = _textTheme(base.textTheme);
    return base.copyWith(
      extensions: [BrandTheme(brand)],
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.page,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 21),
      // The one main action of a screen, in the gym's colour.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand.primary,
          foregroundColor: brand.onPrimary,
          disabledBackgroundColor: AppColors.press,
          disabledForegroundColor: AppColors.textSecondary,
          minimumSize: const Size.fromHeight(54),
          padding: _mainPadding,
          shape: const StadiumBorder(),
          textStyle: _buttonText,
          iconSize: 20,
        ),
      ),
      // A quiet button, beside or under the main one.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.press,
          disabledForegroundColor: AppColors.textSecondary,
          minimumSize: const Size.fromHeight(54),
          padding: _mainPadding,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          textStyle: _buttonText,
          iconSize: 20,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          disabledForegroundColor: AppColors.textSecondary,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: const StadiumBorder(),
          textStyle: _chipText,
          iconSize: 18,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.press,
          disabledBackgroundColor: AppColors.press,
          disabledForegroundColor: AppColors.outline,
          fixedSize: const Size.square(44),
          minimumSize: const Size.square(44),
          padding: EdgeInsets.zero,
          iconSize: 20,
          shape: const CircleBorder(),
        ),
      ),
      actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (context) => const Icon(VoltIcons.back)),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.press,
        selectedColor: AppColors.ink,
        disabledColor: AppColors.press,
        // The chosen one is white on ink, chosen or not while it is off.
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.ink : AppColors.press,
        ),
        labelStyle: _chipText.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected) ? Colors.white : AppColors.ink,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.ink, size: 18),
        deleteIconColor: AppColors.ink,
        showCheckmark: false,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.page,
        hintStyle: _text.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w500, fontSize: 16),
        suffixStyle: _text.copyWith(fontSize: 14),
        helperStyle: textTheme.bodySmall,
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.attention),
        helperMaxLines: 3,
        errorMaxLines: 3,
        prefixIconColor: AppColors.textSecondary,
        prefixIconConstraints: const BoxConstraints(minWidth: 52, minHeight: 48),
        suffixIconColor: AppColors.ink,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: _fieldBorder(AppColors.outline),
        enabledBorder: _fieldBorder(AppColors.outline),
        disabledBorder: _fieldBorder(AppColors.line),
        focusedBorder: _fieldBorder(brand.primary, width: 2),
        errorBorder: _fieldBorder(AppColors.attention),
        focusedErrorBorder: _fieldBorder(AppColors.attention, width: 2),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: 14,
        minLeadingWidth: 22,
        minVerticalPadding: 13,
        minTileHeight: 56,
        iconColor: AppColors.ink,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall,
        leadingAndTrailingTextStyle: textTheme.labelLarge,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.ink : AppColors.markPaused,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.ink : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: const BorderSide(color: AppColors.outline, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: brand.primary,
        linearTrackColor: AppColors.markOff,
        circularTrackColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: AppColors.ink,
        contentTextStyle: _chipText.copyWith(color: Colors.white),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadii.block))),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.page,
        modalBarrierColor: AppColors.ink.withValues(alpha: 0.68),
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.page,
        barrierColor: AppColors.ink.withValues(alpha: 0.68),
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadii.sheet))),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(AppColors.page),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          side: const WidgetStatePropertyAll(BorderSide(color: AppColors.line)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 8)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.tile))),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.page,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.tile),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      // Inside a `SegmentTabs`, which draws the track.
      tabBarTheme: TabBarThemeData(
        indicator: const ShapeDecoration(color: AppColors.ink, shape: StadiumBorder()),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.ink,
        labelStyle: _chipText,
        unselectedLabelStyle: _chipText,
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        splashBorderRadius: BorderRadius.circular(22),
      ),
    );
  }

  static OutlineInputBorder _fieldBorder(Color color, {double width = 1}) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.round),
    borderSide: BorderSide(color: color, width: width),
  );

  static TextTheme _textTheme(TextTheme base) {
    TextStyle style(double size, double line, {double tight = 0, FontWeight weight = FontWeight.w600, Color? color}) =>
        _text.copyWith(
          fontSize: size,
          height: line / size,
          letterSpacing: size * tight,
          fontWeight: weight,
          color: color ?? AppColors.ink,
        );
    return base.copyWith(
      // The number on the large dial.
      displayLarge: style(80, 66, tight: -0.035),
      // An amount or a measurement a page is about.
      displayMedium: style(56, 52, tight: -0.035),
      displaySmall: style(34, 36, tight: -0.035),
      // The welcome pages.
      headlineLarge: style(30, 36, tight: -0.035),
      // The title of a page.
      headlineMedium: style(26, 32, tight: -0.025),
      // The title of a sheet, and a name.
      headlineSmall: style(22, 28, tight: -0.025),
      // A section's heading.
      titleLarge: style(18, 24, tight: -0.018),
      titleMedium: style(16, 22),
      // The first line of a row.
      titleSmall: style(15, 20),
      bodyLarge: style(15, 22, weight: FontWeight.w500),
      bodyMedium: style(14, 20, weight: FontWeight.w500),
      // The second line of a row.
      bodySmall: style(13, 18, weight: FontWeight.w500, color: AppColors.textSecondary),
      labelLarge: style(14, 20),
      labelMedium: style(13, 18),
      labelSmall: style(12, 16, weight: FontWeight.w500),
    );
  }
}
