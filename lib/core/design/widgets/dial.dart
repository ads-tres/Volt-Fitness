import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import '../tokens.dart';

/// Anything a member can count, as the marks of a watch: they start at 12
/// o'clock and go clockwise, and the coloured ones are what is left.
/// [child] sits in the middle, made smaller when it doesn't fit.
class Dial extends StatelessWidget {
  /// [left] of [total], such as 18 of 30 days. More than [most] are shown as
  /// [most] marks, by the share left.
  Dial({
    super.key,
    required this.size,
    required int total,
    required int left,
    this.color,
    this.offColor = AppColors.markOff,
    this.mark,
    this.semanticLabel,
    this.child,
  }) : marks = total <= 0 ? most : min(total, most),
       lit = _lit(total, left),
       days = null;

  /// One mark a day, lit on the [days] that are true.
  const Dial.days({
    super.key,
    required this.size,
    required List<bool> this.days,
    this.color,
    this.offColor = AppColors.markOff,
    this.mark,
    this.semanticLabel,
    this.child,
  }) : marks = days.length,
       lit = days.length;

  static const most = 30;

  static int _lit(int total, int left) {
    if (total <= 0 || left <= 0) return 0;
    if (total <= most) return min(left, total);
    return (left / total * most).round().clamp(1, most);
  }

  final double size;
  final int marks;
  final int lit;
  final List<bool>? days;

  /// The brand's unless set.
  final Color? color;
  final Color offColor;

  /// The width and length of a mark; from [size] unless set.
  final Size? mark;
  final String? semanticLabel;
  final Widget? child;

  Size get _mark =>
      mark ??
      switch (size) {
        >= 200 => const Size(6, 20),
        >= 120 => const Size(4, 13),
        >= 90 => const Size(3.5, 11),
        _ when marks > 20 => const Size(2.5, 8),
        _ when marks > 10 => const Size(3.5, 9),
        _ => const Size(4, 10),
      };

  @override
  Widget build(BuildContext context) {
    final mark = _mark;
    // The square that fits in the circle inside the marks.
    final inside = (size - mark.height * 2) * 0.8;
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: lit.toDouble()),
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (context, shown, child) => CustomPaint(
            painter: _DialPainter(
              marks: marks,
              lit: shown.round(),
              days: days,
              color: color ?? context.brand.primary,
              offColor: offColor,
              mark: mark,
            ),
            child: child,
          ),
          child: child == null
              ? null
              : Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: inside, maxHeight: inside),
                    child: FittedBox(fit: BoxFit.scaleDown, child: child),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.marks,
    required this.lit,
    required this.days,
    required this.color,
    required this.offColor,
    required this.mark,
  });

  final int marks;
  final int lit;
  final List<bool>? days;
  final Color color;
  final Color offColor;
  final Size mark;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Rect.fromLTWH(-mark.width / 2, -size.height / 2, mark.width, mark.height),
      Radius.circular(mark.width / 2),
    );
    canvas.translate(size.width / 2, size.height / 2);
    for (var i = 0; i < marks; i++) {
      final on = i < lit && (days == null || days![i]);
      canvas.drawRRect(shape, Paint()..color = on ? color : offColor);
      canvas.rotate(2 * pi / marks);
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.lit != lit ||
      old.marks != marks ||
      old.color != color ||
      old.offColor != offColor ||
      old.mark != mark ||
      old.days != days;
}

/// The number on a small [Dial], with a word under it when there is room.
class DialNumber extends StatelessWidget {
  const DialNumber(this.number, {super.key, this.size = 19, this.label, this.color, this.ticks = false});

  final String number;
  final double size;
  final String? label;
  final Color? color;

  /// Whether it changes every second.
  final bool ticks;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          number,
          style: textTheme.titleMedium?.copyWith(
            color: color,
            fontSize: size,
            height: size > 30 ? 0.92 : 1.2,
            letterSpacing: size > 30 ? size * -0.035 : 0,
            // Counting down, the digits would otherwise shift.
            fontFeatures: ticks ? const [FontFeature.tabularFigures()] : null,
          ),
        ),
        if (label case final label?)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(label, textAlign: TextAlign.center, style: textTheme.labelMedium),
          ),
      ],
    );
  }
}
