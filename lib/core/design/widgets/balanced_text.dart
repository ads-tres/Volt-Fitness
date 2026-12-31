import 'package:material_ui/material_ui.dart';

/// Centred text whose lines are about as long as each other, so a sentence
/// doesn't leave one word alone on its last line.
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Center(
      heightFactor: 1,
      child: SizedBox(
        width: _width(context, constraints.maxWidth),
        child: Text(text, textAlign: TextAlign.center, style: style),
      ),
    ),
  );

  /// The narrowest the text can be without taking another line.
  double _width(BuildContext context, double most) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    int linesAt(double width) => (painter..layout(maxWidth: width)).computeLineMetrics().length;
    final lines = linesAt(most);
    // No word may be cut to get there.
    var low = painter.minIntrinsicWidth;
    var high = most;
    if (lines > 1) {
      while (high - low > 4) {
        final middle = (low + high) / 2;
        linesAt(middle) > lines ? low = middle : high = middle;
      }
    }
    painter.dispose();
    return high;
  }
}
