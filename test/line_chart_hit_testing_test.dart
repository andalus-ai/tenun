import 'dart:ui' show PictureRecorder;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/chart_scale.dart';
import 'package:tenun/charts/line/line_chart.dart';
import 'package:tenun/charts/line/line_config.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/core/series.dart';
import 'package:tenun_core/core/tooltip.dart';

void main() {
  group('LineChartPainter hit testing', () {
    test('selects a point from a multi-series chart', () {
      final painter = LineChartPainter(
        config: LineChartConfig(
          series: [
            Series(
              type: ChartType.line,
              name: 'Revenue',
              data: [50.0, 60.0, 70.0],
              dataLabels: ['Jan', 'Feb', 'Mar'],
              color: Colors.blue,
            ),
            Series(
              type: ChartType.line,
              name: 'Expenses',
              data: [20.0, 30.0, 40.0],
              dataLabels: ['Jan', 'Feb', 'Mar'],
              color: Colors.red,
            ),
          ],
        ),
        yScale: _lineScale(100),
        startIndex: 0,
        endIndex: 2,
        progress: 1,
        onHover: (_) {},
      );
      _paint(painter);

      expect(painter.hitTest(const Offset(50, 90)), isTrue);
    });

    test('retains original indices for a zoomed visible range', () {
      final painter = LineChartPainter(
        config: LineChartConfig(
          series: [
            Series(
              type: ChartType.line,
              name: 'Revenue',
              data: [10.0, 20.0, 40.0, 60.0, 80.0],
              dataLabels: ['A', 'B', 'C', 'D', 'E'],
            ),
          ],
        ),
        yScale: _lineScale(100),
        startIndex: 2,
        endIndex: 4,
        progress: 1,
        onHover: (_) {},
      );
      _paint(painter);

      expect(painter.hitTest(const Offset(50, 108)), isTrue);
      expect(painter.hitTest(const Offset(290, 36)), isTrue);
    });

    test('keyboard selection follows categories in axis mode', () {
      Object? selected;
      final painter = LineChartPainter(
        config: LineChartConfig(
          series: [
            Series(
              type: ChartType.line,
              name: 'Revenue',
              data: [50.0, 60.0, 70.0],
              dataLabels: ['Jan', 'Feb', 'Mar'],
            ),
            Series(
              type: ChartType.line,
              name: 'Expenses',
              data: [20.0, 30.0, 40.0],
              dataLabels: ['Jan', 'Feb', 'Mar'],
            ),
          ],
          tooltip: ChartTooltip(trigger: TooltipTrigger.axis),
        ),
        yScale: _lineScale(100),
        startIndex: 0,
        endIndex: 2,
        progress: 1,
        onHover: (data) => selected = data,
      );
      _paint(painter);

      expect(painter.keyboardSelectionCount, 3);
      expect(painter.hitTestKeyboardSelection(1), isTrue);
      expect(selected, isNotNull);
      expect(painter.hitTestKeyboardSelection(3), isFalse);
    });

    test('axis trigger selects all series at the nearest category', () {
      var selected = false;
      final painter = LineChartPainter(
        config: LineChartConfig(
          series: [
            Series(
              type: ChartType.line,
              name: 'Revenue',
              data: [50.0, 60.0, 70.0],
              dataLabels: ['Jan', 'Feb', 'Mar'],
              color: Colors.blue,
            ),
            Series(
              type: ChartType.line,
              name: 'Expenses',
              data: [20.0, 30.0, 40.0],
              dataLabels: ['Jan', 'Feb', 'Mar'],
              color: Colors.red,
            ),
          ],
          tooltip: ChartTooltip(trigger: TooltipTrigger.axis),
        ),
        yScale: _lineScale(100),
        startIndex: 0,
        endIndex: 2,
        progress: 1,
        onHover: (data) => selected = data != null,
      );
      _paint(painter);

      // Axis mode spans the plot height, not only the point's circular region.
      expect(painter.hitTest(const Offset(50, 180)), isTrue);
      expect(selected, isTrue);
      expect(painter.hitTest(const Offset(150, 180)), isFalse);
    });

    test('returns false outside rendered point regions', () {
      final painter = LineChartPainter(
        config: LineChartConfig(
          series: [
            Series(type: ChartType.line, data: [50.0, 60.0]),
          ],
        ),
        yScale: _lineScale(100),
        startIndex: 0,
        endIndex: 1,
        progress: 1,
      );
      _paint(painter);

      expect(painter.hitTest(const Offset(10, 10)), isFalse);
    });
  });
}

void _paint(LineChartPainter painter) {
  final recorder = PictureRecorder();
  painter.paint(Canvas(recorder), const Size(300, 200));
  recorder.endRecording().dispose();
}

ChartScale _lineScale(double max) => ChartScale.fromValues(
  [0, max],
  mode: ChartScaleMode.fixed,
  fixedMin: 0,
  fixedMax: max,
);
