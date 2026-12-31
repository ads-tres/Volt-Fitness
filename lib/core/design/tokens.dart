import 'package:material_ui/material_ui.dart';

/// The colours every gym shares. A gym only changes the brand colour
/// (`context.brand.primary`): the dial, the main button and the open tab.
abstract final class AppColors {
  /// Text and second buttons.
  static const ink = Color(0xFF262830);

  /// Supporting text, and the tabs that aren't open.
  static const textSecondary = Color(0xFF646872);

  /// Chevrons, and the outline of fields. Too light for text.
  static const outline = Color(0xFF8A8E98);

  /// Every page and sheet. Sections have no box of their own.
  static const page = Color(0xFFFFFFFF);

  /// Quiet buttons, code boxes and empty days.
  static const press = Color(0xFFF3F3F6);

  /// Between rows, and above the tab bar.
  static const line = Color(0xFFE8E9ED);

  /// The used marks of a dial.
  static const markOff = Color(0xFFE2E3E8);

  /// What is left on a dial that is paused.
  static const markPaused = Color(0xFF9DA1AB);

  /// A bar of a chart, beside the one in the gym's colour.
  static const bar = Color(0xFFC9CBD2);

  /// Active, paid, booked.
  static const success = Color(0xFF0B7A4F);
  static const successTint = Color(0xFFE8F4EF);
  static const onSuccessTint = Color(0xFF0A6B45);

  /// Ends soon, full, late, owed, turned away, and what a form refuses.
  static const attention = Color(0xFF9A4B00);
  static const attentionTint = Color(0xFFFBF1E4);

  /// [attention] on [ink].
  static const attentionOnInk = Color(0xFFFFC46B);
}

abstract final class AppRadii {
  /// The top of a sheet, and dialogs.
  static const sheet = 30.0;

  /// Notices and pictures.
  static const block = 26.0;

  /// Buttons, fields and chips: half their height.
  static const round = 27.0;

  /// Code boxes and small photos.
  static const tile = 18.0;
}

abstract final class AppSpace {
  /// The margin on both sides of a page.
  static const page = 20.0;

  /// Between two sections, before the heading of the second.
  static const section = 28.0;
}
