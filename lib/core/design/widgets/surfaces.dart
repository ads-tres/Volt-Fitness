import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import '../tokens.dart';
import '../volt_icons.dart';
import 'end_row.dart';

/// A white page, which covers the one it opens over.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(color: AppColors.page, child: child);
}

/// A row of a list, or a short section, on the page itself with a thin line
/// under it. Tappable over its full width when [onTap] is set.
class LineRow extends StatelessWidget {
  const LineRow({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(vertical: 14),
    this.onTap,
    this.line = true,
    this.lineAbove = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Off under the last of a list, where the next section starts.
  final bool line;

  /// Also a line over it, as for the first row under something else.
  final bool lineAbove;

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: AppColors.line);
    final content = Container(
      constraints: BoxConstraints(minHeight: onTap == null ? 0 : 51),
      decoration: BoxDecoration(
        border: Border(top: lineAbove ? side : BorderSide.none, bottom: line ? side : BorderSide.none),
      ),
      padding: padding,
      // Without this a short row's content sits at the top.
      alignment: onTap == null ? null : AlignmentDirectional.centerStart,
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

/// The line under a [ListTile] or the like. The tile's own `shape` would
/// paint it on the page's `Material`, which leaves it behind when what is
/// above the row changes height.
class TileLine extends StatelessWidget {
  const TileLine({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    position: DecorationPosition.foreground,
    child: Material(type: MaterialType.transparency, child: child),
  );
}

/// A row that opens something: what it is, a line under it, and a chevron.
class OpenRow extends StatelessWidget {
  const OpenRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.subtitleColor,
    this.leading,
    this.trailing,
    this.line = true,
    this.lineAbove = false,
    this.below,
  });

  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? leading;

  /// Before the chevron.
  final Widget? trailing;

  /// Under the two lines, such as a bar.
  final Widget? below;
  final VoidCallback? onTap;
  final bool line;
  final bool lineAbove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LineRow(
      onTap: onTap,
      line: line,
      lineAbove: lineAbove,
      child: Row(
        children: [
          if (leading case final leading?) ...[leading, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                if (subtitle case final subtitle?) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: textTheme.bodySmall?.copyWith(color: subtitleColor)),
                ],
                if (below case final below?) ...[const SizedBox(height: 8), below],
              ],
            ),
          ),
          if (trailing case final trailing?) ...[const SizedBox(width: 12), trailing],
          if (onTap != null) ...[const SizedBox(width: 8), const Chevron()],
        ],
      ),
    );
  }
}

/// A setting, or a page to open, in a list: its icon, its name and, before
/// the chevron, what it is set to.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.line = true,
    this.lineAbove = false,
  });

  final IconData icon;
  final String label;
  final String? value;

  final VoidCallback? onTap;
  final bool line;
  final bool lineAbove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LineRow(
      onTap: onTap,
      line: line,
      lineAbove: lineAbove,
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 21),
          const SizedBox(width: 14),
          Expanded(
            child: EndRow(
              middle: true,
              start: Text(label, style: textTheme.titleSmall),
              end: Text(
                value ?? '',
                textAlign: TextAlign.end,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Chevron(),
        ],
      ),
    );
  }
}

/// Says that a row opens something.
class Chevron extends StatelessWidget {
  const Chevron({super.key});

  @override
  Widget build(BuildContext context) => const Icon(VoltIcons.forward, size: 18, color: AppColors.outline);
}

/// An icon in a soft circle, at the start of a row.
class IconCircle extends StatelessWidget {
  const IconCircle({super.key, required this.icon, this.size = 44, this.color, this.background = AppColors.press});

  /// Done, or let in.
  const IconCircle.success({super.key, this.icon = VoltIcons.check, this.size = 34})
    : color = AppColors.onSuccessTint,
      background = AppColors.successTint;

  /// Refused, or late.
  const IconCircle.attention({super.key, this.icon = VoltIcons.close, this.size = 34})
    : color = AppColors.attention,
      background = AppColors.attentionTint;

  final IconData icon;
  final double size;
  final Color? color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    child: Icon(icon, size: size * 0.48, color: color ?? AppColors.ink),
  );
}

/// A round button in a header or at the end of a row, such as back, the
/// bell or a call. [dot] marks something new.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.background = AppColors.press,
    this.dot = false,
    this.iconSize = 20,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final Color background;
  final bool dot;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final button = IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: background,
        foregroundColor: color ?? AppColors.ink,
        disabledBackgroundColor: AppColors.press,
        // As big as it looks, so it lines up with the page's edge.
        minimumSize: const Size.square(44),
        maximumSize: const Size.square(44),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(icon, size: iconSize),
    );
    if (!dot) return button;
    return Stack(
      children: [
        button,
        PositionedDirectional(
          top: 9,
          end: 10,
          child: IgnorePointer(
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: context.brand.primary,
                shape: BoxShape.circle,
                border: Border.all(color: background, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A gym's logo in a circle: Volt's own mark before sign-in, and the gym's
/// initials when it has no logo, on [color] or its own colour.
class GymAvatar extends StatelessWidget {
  const GymAvatar({super.key, required this.brand, this.size = 44, this.color});

  final Brand brand;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final logoUrl = brand.logoUrl;
    final initials = Initials(
      name: brand.name,
      size: size,
      background: color ?? brand.primary,
      color: color == null ? brand.onPrimary : Colors.white,
    );
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: brand.isPlatform
            ? ColoredBox(
                color: AppColors.press,
                child: Padding(
                  padding: EdgeInsets.all(size * 0.24),
                  child: Image.asset('assets/brand/volt_mark_red.png', fit: BoxFit.contain),
                ),
              )
            : logoUrl == null
            ? initials
            : Image.network(logoUrl, fit: BoxFit.cover, errorBuilder: (context, error, stack) => initials),
      ),
    );
  }
}

/// The first letters of the first two words of [name] in a circle.
class Initials extends StatelessWidget {
  const Initials({
    super.key,
    required this.name,
    this.size = 44,
    this.background = AppColors.ink,
    this.color = Colors.white,
  });

  final String name;
  final double size;
  final Color background;
  final Color color;

  static String of(String name) => name
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word.characters.first.toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: Text(
          of(name),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color, fontSize: size * 0.32, height: 1.2),
        ),
      ),
    ),
  );
}
