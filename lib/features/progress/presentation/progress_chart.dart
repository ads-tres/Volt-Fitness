import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/time/local_date.dart';

/// A measure over time: a line through each day measured, spaced by date,
/// with the lowest and highest values marked. Two points or more.
class ProgressChart extends StatelessWidget {
  const ProgressChart({super.key, required this.points, required this.color, required this.label});

  /// Oldest first.
  final List<(LocalDate, double)> points;
  final Color color;

  /// Formats a value for the axis, such as "79.1 kg".
  final String Function(double value) label;

  @override
  Widget build(BuildContext context) {
    final values = [for (final (_, value) in points) value];
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    final small = Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary);
    return Semantics(
      label: '${label(points.first.$2)} → ${label(points.last.$2)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label(high), style: small),
          const SizedBox(height: 4),
          SizedBox(
            height: 120,
            width: double.infinity,
            child: CustomPaint(
              painter: _LinePainter(points: points, low: low, high: high, color: color),
            ),
          ),
          const SizedBox(height: 4),
          Text(label(low), style: small),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.points, required this.low, required this.high, required this.color});

  final List<(LocalDate, double)> points;
  final double low;
  final double high;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final first = points.first.$1;
    final days = first.daysUntil(points.last.$1);
    final span = high - low;
    Offset at((LocalDate, double) point) => Offset(
      days == 0 ? size.width / 2 : size.width * first.daysUntil(point.$1) / days,
      span == 0 ? size.height / 2 : size.height - size.height * (point.$2 - low) / span,
    );

    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    canvas
      ..drawLine(Offset.zero, Offset(size.width, 0), grid)
      ..drawLine(Offset(0, size.height), Offset(size.width, size.height), grid);

    final path = Path()..moveTo(at(points.first).dx, at(points.first).dy);
    for (final point in points.skip(1)) {
      path.lineTo(at(point).dx, at(point).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    final dot = Paint()..color = color;
    for (final point in points) {
      canvas.drawCircle(at(point), 3.5, dot);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.points != points || old.color != color;
}
