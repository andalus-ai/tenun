import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/line/line_chart.dart';
import 'package:tenun/charts/line/line_config.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/core/series.dart';

void main() {
  group('LineChartPainter hit testing', () {
    test('selects a point from a multi-series chart', () {
      dynamic selected;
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
        maxY: 100,
        startIndex: 0,
        endIndex: 2,
        progress: 1,
        onHover: (hit) => selected = hit,
      );
      _paint(painter);

      expect(painter.hitTest(const Offset(50, 90)), isTrue);
      expect(selected.index, 0);
      expect(selected.label, 'Jan');
      expect(selected.seriesName, 'Revenue');
    });

    test('retains original indices for a zoomed visible range', () {
      dynamic selected;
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
        maxY: 100,
        startIndex: 2,
        endIndex: 4,
        progress: 1,
        onHover: (hit) => selected = hit,
      );
      _paint(painter);

      expect(painter.hitTest(const Offset(50, 108)), isTrue);
      expect(selected.index, 2);
      expect(selected.label, 'C');
      expect(painter.hitTest(const Offset(290, 36)), isTrue);
      expect(selected.index, 4);
    });

    test('returns false outside rendered point regions', () {
      dynamic selected;
      final painter = LineChartPainter(
        config: LineChartConfig(
          series: [Series(type: ChartType.line, data: [50.0, 60.0])],
        ),
        maxY: 100,
        startIndex: 0,
        endIndex: 1,
        progress: 1,
        onHover: (hit) => selected = hit,
      );
      _paint(painter);

      expect(painter.hitTest(const Offset(10, 10)), isFalse);
      expect(selected, isNull);
    });
  });
}

void _paint(LineChartPainter painter) {
  final recorder = PictureRecorder();
  painter.paint(Canvas(recorder), const Size(300, 200));
  recorder.endRecording().dispose();
}
