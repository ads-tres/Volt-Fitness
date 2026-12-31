import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../time/local_date.dart';

/// Where a goal lies on a [ProgressChart]: "Goal 76 kg by Mar 1".
typedef ChartGoal = ({double value, String label});

/// A measure over time: a line through each day measured, spaced by date,
/// over round values, with the goal as a dashed line. Two points or more.
class ProgressChart extends StatelessWidget {
  const ProgressChart({
    super.key,
    required this.points,
    required this.color,
    required this.label,
    required this.day,
    this.goal,
  });

  /// Oldest first.
  final List<(LocalDate, double)> points;
  final Color color;

  /// Formats a value for the axis, such as "79.1 kg".
  final String Function(double value) label;

  /// Formats a day under the chart, such as "Nov 1".
  final String Function(LocalDate day) day;
  final ChartGoal? goal;

  static const _height = 118.0;

  /// Keeps the first point's ring inside, and the last clear of the values.
  static const _before = 12.0;
  static const _after = 72.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final small = textTheme.labelSmall?.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w500);
    final scale = ChartScale.around([for (final (_, value) in points) value, ?goal?.value]);
    final first = points.first.$1;
    final days = max(1, first.daysUntil(points.last.$1));

    return Semantics(
      label: '${label(points.first.$2)} → ${label(points.last.$2)}',
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            double y(double value) => _height * (1 - scale.share(value));
            Offset at((LocalDate, double) point) =>
                Offset(_before + (width - _before - _after) * first.daysUntil(point.$1) / days, y(point.$2));

            // The last day is said beside the latest value.
            final named = <(double, LocalDate)>[];
            for (final point in points.length > 2 ? points.take(points.length - 1) : points) {
              final x = at(point).dx - _before;
              if (named.isEmpty || x - named.last.$1 >= 90) named.add((x, point.$1));
            }

            return SizedBox(
              height: _height + 56,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: _height,
                    child: CustomPaint(
                      painter: _LinePainter(
                        points: [for (final point in points) at(point)],
                        lines: [
                          for (final value in scale.lines)
                            if (value != goal?.value) y(value),
                        ],
                        goal: goal == null ? null : y(goal!.value),
                        color: color,
                      ),
                    ),
                  ),
                  for (final (index, value) in scale.lines.reversed.indexed)
                    // The goal says its own value, and needs room under it.
                    if (goal == null || (y(value) - y(goal!.value)).abs() >= 18)
                      Positioned(
                        right: 0,
                        top: y(value) + 3,
                        child: Text(index == 0 ? label(value) : _plain(value), style: small),
                      ),
                  if (goal case final goal?)
                    Positioned(
                      right: 0,
                      top: y(goal.value) + 5,
                      child: Text(
                        goal.label,
                        style: small?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
                      ),
                    ),
                  for (final (x, date) in named)
                    Positioned(
                      left: x,
                      top: _height + 34,
                      child: Text(day(date), style: small),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// "80" under "82 kg".
  static String _plain(double value) => value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Round values over and under those charted: 76, 78, 80 and 82 for a weight
/// that went from 82 to 79.1 with a goal of 76.
@immutable
final class ChartScale {
  const ChartScale._(this.lines);

  factory ChartScale.around(List<double> values) {
    final low = values.reduce(min);
    final high = values.reduce(max);
    final span = high - low;
    // Three steps, each 1, 2, 2.5 or 5 of some power of ten.
    final least = (span == 0 ? max(high.abs() * 0.03, 0.3) : span) / 3;
    final power = pow(10, (log(least) / ln10).floor()).toDouble();
    // A whisker of slack for what doubles can't hold exactly.
    final step = [
      for (final share in const [1.0, 2.0, 2.5, 5.0, 10.0]) share * power,
    ].firstWhere((step) => step >= least - 1e-9);
    final from = (low / step + 1e-9).floor();
    final to = max((high / step - 1e-9).ceil(), from + 1);
    return ChartScale._([for (var line = from; line <= to; line++) line * step]);
  }

  /// Lowest first.
  final List<double> lines;

  /// How far up [value] is, from 0 to 1.
  double share(double value) => (value - lines.first) / (lines.last - lines.first);
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.points, required this.lines, required this.goal, required this.color});

  final List<Offset> points;
  final List<double> lines;
  final double? goal;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (final y in lines) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final line = Path()..addPolygon(points, false);
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.08));

    if (goal case final y?) {
      final dash = Paint()
        ..color = AppColors.ink
        ..strokeWidth = 1.5;
      for (var x = 0.0; x < size.width; x += 9) {
        canvas.drawLine(Offset(x, y), Offset(min(x + 5, size.width), y), dash);
      }
    }

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    for (final point in points) {
      final radius = point == points.last ? 6.0 : 3.5;
      canvas
        ..drawCircle(point, radius + 3, Paint()..color = AppColors.page)
        ..drawCircle(point, radius, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.points != points || old.goal != goal || old.color != color || old.lines != lines;
}

/// A measure's line on its own, for a row: its last value marked.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.points, required this.color, this.size = const Size(52, 30)});

  /// Oldest first; two or more.
  final List<(LocalDate, double)> points;
  final Color color;
  final Size size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: size,
    painter: _SparkPainter(points: points, color: color),
  );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter({required this.points, required this.color});

  final List<(LocalDate, double)> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const edge = 4.0;
    final values = [for (final (_, value) in points) value];
    final low = values.reduce(min);
    final span = values.reduce(max) - low;
    final first = points.first.$1;
    final days = max(1, first.daysUntil(points.last.$1));
    Offset at((LocalDate, double) point) => Offset(
      1 + (size.width - edge - 1) * first.daysUntil(point.$1) / days,
      span == 0 ? size.height / 2 : edge + (size.height - 2 * edge) * (1 - (point.$2 - low) / span),
    );
    canvas
      ..drawPath(
        Path()..addPolygon([for (final point in points) at(point)], false),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(at(points.last), edge, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.points != points || old.color != color;
}
