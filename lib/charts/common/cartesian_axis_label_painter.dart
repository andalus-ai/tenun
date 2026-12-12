import 'package:flutter/material.dart';

/// Horizontal placement of a label relative to its anchor point.
enum CartesianLabelHorizontalAlignment { left, center, right }

/// Vertical placement of a label relative to its anchor point.
enum CartesianLabelVerticalAlignment { top, center, bottom }

/// Shared text measurement and placement for Cartesian axis labels.
abstract final class CartesianAxisLabelPainter {
  /// Lays out [text] with [style] and paints it around [anchor].
  ///
  /// The anchor is the left/center/right and top/center/bottom reference point
  /// selected by the alignment arguments. Tick generation and formatting
  /// remain the responsibility of the chart family.
  static void paint(
    Canvas canvas,
    String text,
    Offset anchor, {
    required TextStyle style,
    TextDirection textDirection = TextDirection.ltr,
    CartesianLabelHorizontalAlignment horizontalAlignment =
        CartesianLabelHorizontalAlignment.left,
    CartesianLabelVerticalAlignment verticalAlignment =
        CartesianLabelVerticalAlignment.top,
  }) {
    if (text.isEmpty || !anchor.dx.isFinite || !anchor.dy.isFinite) return;

    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
    )..layout();

    final dx = switch (horizontalAlignment) {
      CartesianLabelHorizontalAlignment.left => anchor.dx,
      CartesianLabelHorizontalAlignment.center =>
        anchor.dx - painter.width / 2,
      CartesianLabelHorizontalAlignment.right => anchor.dx - painter.width,
    };
    final dy = switch (verticalAlignment) {
      CartesianLabelVerticalAlignment.top => anchor.dy,
      CartesianLabelVerticalAlignment.center => anchor.dy - painter.height / 2,
      CartesianLabelVerticalAlignment.bottom => anchor.dy - painter.height,
    };

    painter.paint(canvas, Offset(dx, dy));
  }
}
