import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../localization/l10n.dart';
import '../brand.dart';
import '../tokens.dart';
import '../volt_icons.dart';
import 'end_row.dart';
import 'surfaces.dart';

/// How much a button stands out.
enum ButtonTone {
  /// The one main action of a screen, in the gym's colour.
  main,

  /// A strong second one, in ink.
  second,

  /// Beside or under another, in soft grey.
  quiet;

  /// The style of a button with this tone. [compact] ones are as wide as
  /// their label and 44 high, for rows.
  ButtonStyle style(BuildContext context, {bool compact = false}) {
    final brand = context.brand;
    final (background, foreground) = switch (this) {
      main => (brand.primary, brand.onPrimary),
      second => (AppColors.ink, Colors.white),
      quiet => (AppColors.press, AppColors.ink),
    };
    return FilledButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      minimumSize: compact ? const Size(0, 44) : null,
      padding: compact ? const EdgeInsets.symmetric(horizontal: 18, vertical: 8) : null,
      iconSize: compact ? 17 : null,
      textStyle: compact ? Theme.of(context).textTheme.labelLarge : null,
    );
  }
}

/// A full-width button, and in rows a [compact] one. Shows a spinner and
/// ignores taps while [isLoading], without greying out.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.tone = ButtonTone.main,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final ButtonTone tone;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = tone.style(context, compact: compact);
    return FilledButton(
      onPressed: onPressed == null && !isLoading ? null : (isLoading ? () {} : onPressed),
      style: style,
      child: isLoading
          ? SizedBox.square(
              dimension: compact ? 18 : 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: style.foregroundColor?.resolve(const {})),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon case final icon?) ...[Icon(icon), SizedBox(width: compact ? 7 : 10)],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}

/// An inline error under a form field.
class FormMessage extends StatelessWidget {
  const FormMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(VoltIcons.alert, size: 18, color: AppColors.attention),
      const SizedBox(width: 6),
      Expanded(
        child: Text(message, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.attention)),
      ),
    ],
  );
}

/// What a field is for, above [child], the field. Read out with it.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        child,
      ],
    ),
  );
}

/// A section's heading with an optional action on the right, like "See all".
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.space = 8});

  final String title;
  final Widget? action;

  /// Before what it is the heading of.
  final double space;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: space),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        ),
        ?action,
      ],
    ),
  );
}

/// The top of a page: its title, after a round back button on the pages
/// that open from another, and an action at the end.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.onBack, this.trailing});

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: onBack == null && trailing == null ? 0 : 44),
    child: Row(
      children: [
        if (onBack != null) ...[
          RoundButton(icon: VoltIcons.back, tooltip: context.l10n.back, onPressed: onBack),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
        ),
        if (trailing case final trailing?) ...[const SizedBox(width: 12), trailing],
      ],
    ),
  );
}

/// A label on the left and its value on the right, 50 high, with a line
/// over it. [action] can stand at the end, such as "Freeze".
class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.label,
    required this.value,
    this.note,
    this.strong = false,
    this.valueColor,
    this.action,
    this.line = true,
  });

  final String label;

  /// Small under the label.
  final String? note;
  final String value;

  /// For a total.
  final bool strong;
  final Color? valueColor;
  final Widget? action;
  final bool line;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: EdgeInsets.symmetric(vertical: action == null ? 14 : 9),
      decoration: BoxDecoration(
        border: Border(top: line ? const BorderSide(color: AppColors.line) : BorderSide.none),
      ),
      child: Row(
        children: [
          Expanded(
            child: EndRow(
              gap: 14,
              middle: true,
              start: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: strong
                        ? textTheme.labelLarge
                        : textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  ),
                  if (note case final note?) Text(note, style: textTheme.bodySmall),
                ],
              ),
              end: Text(
                value,
                textAlign: TextAlign.end,
                style: textTheme.labelLarge?.copyWith(color: valueColor),
              ),
            ),
          ),
          if (action case final action?) ...[const SizedBox(width: 14), action],
        ],
      ),
    );
  }
}

/// Choosing one of a few: a dot, what it is, and what it costs.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.subtitleColor,
    this.trailing,
    this.line = true,
  });

  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final bool line;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: LineRow(
        padding: const EdgeInsets.symmetric(vertical: 12),
        onTap: onTap,
        line: line,
        child: Row(
          children: [
            ChoiceDot(selected: selected),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  if (subtitle case final subtitle?) ...[
                    const SizedBox(height: 1),
                    Text(subtitle, style: textTheme.bodySmall?.copyWith(color: subtitleColor)),
                  ],
                ],
              ),
            ),
            if (trailing case final trailing?) ...[const SizedBox(width: 12), trailing],
          ],
        ),
      ),
    );
  }
}

/// The dot of a [ChoiceRow].
class ChoiceDot extends StatelessWidget {
  const ChoiceDot({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.page,
      border: Border.all(color: selected ? AppColors.ink : AppColors.outline, width: selected ? 7 : 1.5),
    ),
  );
}

/// The parts of a list to choose from, on one grey track: the chosen one in
/// ink. Scrolls sideways when the labels don't fit.
class SegmentBar<T> extends StatelessWidget {
  const SegmentBar({super.key, required this.options, required this.selected, required this.onSelected, this.name});

  /// Keys each part `{name}-{value}`, with an enum's value by its name.
  final String? name;

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) => SegmentTrack(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final needs = [
          for (final width in _labelWidths(context, [for (final (_, label) in options) label]))
            width + _Segment.sidePadding * 2,
        ];
        final share = constraints.maxWidth / options.length;
        final sum = needs.fold(0.0, (sum, need) => sum + need);
        // Of the same width when they fit so, else each with what it needs
        // and as much of what is left.
        final spare = max(0.0, (constraints.maxWidth - sum) / options.length);
        final isEven = needs.every((need) => need <= share);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (index, (value, label)) in options.indexed)
                SizedBox(
                  width: isEven ? share : needs[index] + spare,
                  child: _Segment(
                    key: switch ((name, value)) {
                      (final name?, final Enum value) => Key('$name-${value.name}'),
                      (final name?, _) => Key('$name-$value'),
                      _ => ValueKey(value),
                    },
                    label: label,
                    selected: value == selected,
                    onTap: onSelected == null ? null : () => onSelected!(value),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

/// How wide each of [labels] is on a pill, at the phone's text size.
List<double> _labelWidths(BuildContext context, List<String> labels) {
  final style = Theme.of(context).textTheme.labelLarge;
  final scaler = MediaQuery.textScalerOf(context);
  final direction = Directionality.of(context);
  return [
    for (final label in labels)
      () {
        final text = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: direction,
          textScaler: scaler,
        )..layout();
        final width = text.width.ceilToDouble();
        text.dispose();
        return width;
      }(),
  ];
}

class _Segment extends StatelessWidget {
  const _Segment({super.key, required this.label, required this.selected, required this.onTap});

  static const sidePadding = 14.0;

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? AppColors.ink : Colors.transparent,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: selected ? Colors.white : AppColors.ink),
          ),
        ),
      ),
    ),
  );
}

/// The grey track of a [SegmentBar], or around a `TabBar`.
class SegmentTrack extends StatelessWidget {
  const SegmentTrack({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.press,
    borderRadius: BorderRadius.circular(AppRadii.block),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: const EdgeInsets.all(4), child: child),
  );
}

/// One of a few short things to choose, as pills of the same width, the
/// chosen one in ink: two to a row, or three when there are just three.
class PillChoice<T> extends StatelessWidget {
  const PillChoice({super.key, required this.options, required this.selected, required this.onSelected, this.name});

  final List<(T, String)> options;
  final T? selected;

  /// Null while it can't be changed.
  final ValueChanged<T>? onSelected;

  /// Keys each `{name}-{value}`, with an enum's value by its name.
  final String? name;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 8.0;
      double wide(int across) => (constraints.maxWidth - gap * (across - 1)) / across;
      final longest = _labelWidths(context, [for (final (_, label) in options) label]).fold(0.0, max);
      // The chip's own space at both sides.
      bool fits(int across) => longest + 34 <= wide(across);
      final across = options.length == 3 && fits(3)
          ? 3
          : options.length > 1 && fits(2)
          ? 2
          : 1;
      return Wrap(
        spacing: gap,
        // A chip has some room of its own above and below.
        runSpacing: gap - 4,
        children: [
          for (final (value, label) in options)
            SizedBox(
              // A hair less, so that rounding doesn't wrap the last of a row.
              width: across == 1 ? null : wide(across) - 0.01,
              child: ChoiceChip(
                key: switch ((name, value)) {
                  (final name?, final Enum value) => Key('$name-${value.name}'),
                  (final name?, _) => Key('$name-$value'),
                  _ => null,
                },
                label: across == 1
                    ? Text(label)
                    : SizedBox(
                        width: double.infinity,
                        child: Text(label, textAlign: TextAlign.center),
                      ),
                selected: selected == value,
                onSelected: onSelected == null ? null : (_) => onSelected!(value),
              ),
            ),
        ],
      );
    },
  );
}

/// Buttons two to a row, each pair as tall as the taller one.
class PairGrid extends StatelessWidget {
  const PairGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      for (var row = 0; row < children.length; row += 2)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Expanded(child: children[row]),
              if (row + 1 < children.length)
                Expanded(child: children[row + 1])
              else if (children.length > 1)
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
    ],
  );
}

/// An action as a round icon with its name under it, in a grid.
class CircleAction extends StatelessWidget {
  const CircleAction({super.key, required this.icon, required this.label, required this.onTap, this.size = 52});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: size,
                height: size,
                decoration: const BoxDecoration(color: AppColors.press, shape: BoxShape.circle),
                child: Icon(icon, size: size * 0.46),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: (size > 50 ? textTheme.labelMedium : textTheme.labelSmall)?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A number the page is about, with its unit small beside it: "1,500 ETB".
class BigAmount extends StatelessWidget {
  const BigAmount({super.key, required this.number, required this.unit, this.small = false});

  final String number;
  final String unit;

  /// For an amount beside its button.
  final bool small;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          text: number,
          children: [TextSpan(text: ' $unit', style: small ? textTheme.titleSmall : textTheme.titleLarge)],
        ),
        maxLines: 1,
        style: small ? textTheme.displaySmall : textTheme.displayMedium,
      ),
    );
  }
}

/// "Active", "Paid" or "Owes 300 ETB", in the colour of what it means.
class StatusText extends StatelessWidget {
  const StatusText(this.label, {super.key, this.color = AppColors.textSecondary, this.icon, this.textAlign});

  const StatusText.success(this.label, {super.key, this.icon, this.textAlign}) : color = AppColors.success;

  const StatusText.attention(this.label, {super.key, this.icon, this.textAlign}) : color = AppColors.attention;

  final String label;
  final Color color;
  final IconData? icon;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      textAlign: textAlign,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
    );
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        Flexible(child: text),
      ],
    );
  }
}
