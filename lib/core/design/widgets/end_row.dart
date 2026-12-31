import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Something on the left and its value at the right edge. Each takes the
/// room it needs; when both don't fit on a line, the value gets up to 60% of
/// the width and wraps, as Amharic at large text can. A plain `Row` would
/// halve the width, and leave a gap after a short value.
class EndRow extends MultiChildRenderObjectWidget {
  EndRow({super.key, required Widget start, required Widget end, this.gap = 12, this.middle = false})
    : super(children: [start, end]);

  final double gap;

  /// Lines up the middles of the two rather than their tops.
  final bool middle;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEndRow(gap: gap, middle: middle, direction: Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderEndRow).update(gap: gap, middle: middle, direction: Directionality.of(context));
}

class _EndRowData extends ContainerBoxParentData<RenderBox> {}

class _RenderEndRow extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _EndRowData>, RenderBoxContainerDefaultsMixin<RenderBox, _EndRowData> {
  _RenderEndRow({required this.gap, required this.middle, required this.direction});

  double gap;
  bool middle;
  TextDirection direction;

  void update({required double gap, required bool middle, required TextDirection direction}) {
    if (gap == this.gap && middle == this.middle && direction == this.direction) return;
    this.gap = gap;
    this.middle = middle;
    this.direction = direction;
    markNeedsLayout();
  }

  RenderBox get _start => firstChild!;
  RenderBox get _end => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EndRowData) child.parentData = _EndRowData();
  }

  /// How wide each may be in [width]: the end first, as the start fills the
  /// rest.
  ({double start, double end}) _share(double width) {
    final room = max(0.0, width - gap);
    final free = room - _start.getMaxIntrinsicWidth(double.infinity);
    final end = min(_end.getMaxIntrinsicWidth(double.infinity).ceilToDouble(), max(free, room * 0.6));
    return (start: max(0, room - end), end: end);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _start.getMinIntrinsicWidth(height) + gap + _end.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _start.getMaxIntrinsicWidth(height) + gap + _end.getMaxIntrinsicWidth(height);

  double _heightAt(double width) {
    final share = _share(width);
    return max(_start.getMaxIntrinsicHeight(share.start), _end.getMaxIntrinsicHeight(share.end));
  }

  @override
  double computeMinIntrinsicHeight(double width) => _heightAt(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightAt(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToHighestActualBaseline(baseline);

  Size _lay(BoxConstraints constraints, Size Function(RenderBox child, BoxConstraints constraints) lay) {
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : getMaxIntrinsicWidth(double.infinity);
    final share = _share(width);
    final start = lay(_start, BoxConstraints(maxWidth: share.start));
    final end = lay(_end, BoxConstraints(maxWidth: share.end));
    return constraints.constrain(Size(width, max(start.height, end.height)));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _lay(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  void performLayout() {
    size = _lay(constraints, ChildLayoutHelper.layoutChild);
    double top(RenderBox child) => middle ? (size.height - child.size.height) / 2 : 0;
    final fromLeft = direction == TextDirection.ltr;
    (_start.parentData! as _EndRowData).offset = Offset(fromLeft ? 0 : size.width - _start.size.width, top(_start));
    (_end.parentData! as _EndRowData).offset = Offset(fromLeft ? size.width - _end.size.width : 0, top(_end));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
