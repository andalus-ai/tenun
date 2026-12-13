import 'package:flutter/painting.dart';

/// Resolves a tooltip's top-left position inside an overlay viewport.
///
/// [anchor] and [viewport] must use the same coordinate space. The tooltip is
/// first placed to the right and below the anchor, flips when that side does
/// not fit, and is finally clamped to the viewport's safe margin.
abstract final class CartesianTooltipPlacement {
  static Offset resolve({
    required Offset anchor,
    required Rect viewport,
    required Size tooltipSize,
    double gap = 8,
    double margin = 8,
  }) {
    if (!_isFinite(anchor.dx) ||
        !_isFinite(anchor.dy) ||
        !_isFinite(viewport.left) ||
        !_isFinite(viewport.top) ||
        !_isFinite(viewport.right) ||
        !_isFinite(viewport.bottom) ||
        !_isFinite(tooltipSize.width) ||
        !_isFinite(tooltipSize.height) ||
        !_isFinite(gap) ||
        !_isFinite(margin) ||
        viewport.isEmpty ||
        tooltipSize.width < 0 ||
        tooltipSize.height < 0 ||
        gap < 0 ||
        margin < 0) {
      return viewport.topLeft;
    }

    final safeLeft = viewport.left + margin;
    final safeTop = viewport.top + margin;
    final safeRight = viewport.right - margin;
    final safeBottom = viewport.bottom - margin;

    var left = anchor.dx + gap;
    var top = anchor.dy + gap;

    if (left + tooltipSize.width > safeRight) {
      left = anchor.dx - gap - tooltipSize.width;
    }
    if (top + tooltipSize.height > safeBottom) {
      top = anchor.dy - gap - tooltipSize.height;
    }

    final maxLeft = safeRight - tooltipSize.width;
    final maxTop = safeBottom - tooltipSize.height;
    left = maxLeft < safeLeft
        ? safeLeft
        : left.clamp(safeLeft, maxLeft).toDouble();
    top = maxTop < safeTop
        ? safeTop
        : top.clamp(safeTop, maxTop).toDouble();

    return Offset(left, top);
  }

  static bool _isFinite(double value) => value.isFinite;
}
