import 'package:material_ui/material_ui.dart';

/// Shared low-level canvas primitives for Cartesian chart grids and axes.
///
/// Chart families remain responsible for calculating tick positions, plot
/// bounds, orientation, and styling. This class only draws the supplied
/// geometry so Bar, Line, and later Cartesian families share identical
/// clipping-independent line mechanics.
abstract final class CartesianGridPainter {
  /// Draws horizontal lines at [horizontalLines] (canvas Y coordinates) and
  /// vertical lines at [verticalLines] (canvas X coordinates).
  static void drawGrid(
    Canvas canvas,
    Rect bounds, {
    Iterable<double> horizontalLines = const <double>[],
    Iterable<double> verticalLines = const <double>[],
    required Paint paint,
  }) {
    if (bounds.isEmpty) return;

    for (final y in horizontalLines) {
      if (!y.isFinite || y < bounds.top || y > bounds.bottom) continue;
      canvas.drawLine(Offset(bounds.left, y), Offset(bounds.right, y), paint);
    }

    for (final x in verticalLines) {
      if (!x.isFinite || x < bounds.left || x > bounds.right) continue;
      canvas.drawLine(Offset(x, bounds.top), Offset(x, bounds.bottom), paint);
    }
  }

  /// Draws the conventional left and bottom Cartesian axes.
  static void drawAxes(
    Canvas canvas,
    Rect bounds, {
    required Paint paint,
    bool showLeft = true,
    bool showBottom = true,
  }) {
    if (bounds.isEmpty) return;

    if (showBottom) {
      canvas.drawLine(
        Offset(bounds.left, bounds.bottom),
        Offset(bounds.right, bounds.bottom),
        paint,
      );
    }
    if (showLeft) {
      canvas.drawLine(
        Offset(bounds.left, bounds.top),
        Offset(bounds.left, bounds.bottom),
        paint,
      );
    }
  }
}
