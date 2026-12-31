import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import '../tokens.dart';
import 'controls.dart';
import 'end_row.dart';
import 'surfaces.dart';

/// A receipt or an invoice as a piece of paper with a torn edge: whose it
/// is, its [status], the amount it is about, what for, and its [rows] under
/// a dashed line.
class Paper extends StatelessWidget {
  const Paper({
    super.key,
    required this.status,
    required this.amount,
    required this.unit,
    required this.about,
    required this.rows,
    this.below,
  });

  final Widget status;
  final String amount;
  final String unit;
  final String about;

  /// `DetailRow`s; the first has no line over it.
  final List<Widget> rows;

  /// After the rows, such as a note.
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final textTheme = Theme.of(context).textTheme;
    return TornPaper(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EndRow(
            middle: true,
            start: Row(
              children: [
                GymAvatar(brand: brand, size: 40),
                const SizedBox(width: 12),
                Expanded(child: Text(brand.name, style: textTheme.titleSmall)),
              ],
            ),
            end: status,
          ),
          const SizedBox(height: 26),
          BigAmount(number: amount, unit: unit),
          const SizedBox(height: 8),
          Text(
            about,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w500, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 22),
          const CustomPaint(painter: _DashPainter(), child: SizedBox(height: 1.5)),
          const SizedBox(height: 4),
          ...rows,
          ?below,
        ],
      ),
    );
  }
}

/// [child] on a piece of paper torn off at the bottom.
class TornPaper extends StatelessWidget {
  const TornPaper({super.key, required this.child, required this.padding});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _PaperPainter(),
    child: Padding(
      padding: padding.copyWith(bottom: padding.bottom + _PaperPainter.teeth),
      child: child,
    ),
  );
}

/// Paper in a thin border, round at the top and torn at the bottom.
class _PaperPainter extends CustomPainter {
  const _PaperPainter();

  static const teeth = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 0.75;
    final right = size.width - inset;
    final edge = size.height - teeth;
    // As many whole teeth as fit, about 16 wide.
    final count = (size.width / 16).round();
    final width = (right - inset) / count;
    final path = Path()
      ..moveTo(inset, edge)
      ..lineTo(inset, AppRadii.block)
      ..arcToPoint(const Offset(AppRadii.block, inset), radius: const Radius.circular(AppRadii.block))
      ..lineTo(right - AppRadii.block, inset)
      ..arcToPoint(Offset(right, AppRadii.block), radius: const Radius.circular(AppRadii.block))
      ..lineTo(right, edge);
    for (var i = count; i > 0; i--) {
      path
        ..lineTo(inset + width * (i - 0.5), size.height - inset)
        ..lineTo(inset + width * (i - 1), edge);
    }
    path.close();
    canvas
      ..drawPath(path, Paint()..color = AppColors.page)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFFD9DAE0),
      );
  }

  @override
  bool shouldRepaint(_PaperPainter old) => false;
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC9CBD2)
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 7.5) {
      canvas.drawLine(Offset(x, 0.75), Offset((x + 4.5).clamp(0, size.width), 0.75), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}
