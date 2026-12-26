// Custom painter for grid lines
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../common/chart_scale.dart';
import 'scatter_config.dart';

class GridPainter extends CustomPainter {
  final ScatterChartConfig config;
  final ChartScale yScale;

  GridPainter({required this.config, required this.yScale});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    final Paint axisPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final xSpan = config.maxX - config.minX;
    final displayMinY = yScale.scaleValue(config.minY);
    final displayMaxY = yScale.scaleValue(config.maxY);
    final ySpan = displayMaxY - displayMinY;
    if (!xSpan.isFinite || xSpan <= 0 || !ySpan.isFinite || ySpan <= 0) {
      _drawAxes(canvas, size, axisPaint);
      return;
    }

    // Draw vertical grid lines (for x-axis)
    final xInterval = _calculateAxisInterval(xSpan, 5);

    for (double x = config.minX; x <= config.maxX; x += xInterval) {
      final pixelX = (x - config.minX) / xSpan * size.width;
      canvas.drawLine(
        Offset(pixelX, 0),
        Offset(pixelX, size.height),
        gridPaint,
      );
    }

    // Draw horizontal grid lines (for y-axis)
    final visibleScale = ChartScale.fromValues(
      [displayMinY, displayMaxY],
      mode: ChartScaleMode.fixed,
      fixedMin: displayMinY,
      fixedMax: displayMaxY,
      tickCount: yScale.tickCount,
    );

    for (final tick in visibleScale.ticks) {
      final pixelY = size.height - (tick - displayMinY) / ySpan * size.height;
      canvas.drawLine(Offset(0, pixelY), Offset(size.width, pixelY), gridPaint);
    }

    // Draw axes
    _drawAxes(canvas, size, axisPaint);
  }

  void _drawAxes(Canvas canvas, Size size, Paint axisPaint) {
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      axisPaint,
    ); // x-axis
    canvas.drawLine(Offset(0, 0), Offset(0, size.height), axisPaint); // y-axis
  }

  double _calculateAxisInterval(double range, int desiredDivisions) {
    if (!range.isFinite || range <= 0) return 1;
    // Calculate a nice interval value
    final rawInterval = range / desiredDivisions;
    final magnitude = math.pow(10, (math.log(rawInterval) / math.ln10).floor());
    final normalized = rawInterval / magnitude;

    double niceInterval;
    if (normalized < 1.5) {
      niceInterval = 1;
    } else if (normalized < 3) {
      niceInterval = 2;
    } else if (normalized < 7) {
      niceInterval = 5;
    } else {
      niceInterval = 10;
    }

    return niceInterval * magnitude;
  }

  @override
  bool shouldRepaint(covariant GridPainter oldDelegate) {
    return oldDelegate.config.minX != config.minX ||
        oldDelegate.config.maxX != config.maxX ||
        oldDelegate.config.minY != config.minY ||
        oldDelegate.config.maxY != config.maxY ||
        oldDelegate.config.grid != config.grid ||
        oldDelegate.yScale.min != yScale.min ||
        oldDelegate.yScale.max != yScale.max ||
        oldDelegate.yScale.factor != yScale.factor;
  }
}
