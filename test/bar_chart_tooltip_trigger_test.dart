import 'dart:ui' show PictureRecorder;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/bar/bar_chart.dart';
import 'package:tenun/charts/bar/bar_config.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/core/series.dart';
import 'package:tenun_core/core/tooltip.dart';

void main() {
  group('BarChartPainter tooltip triggers', () {
    test('item trigger returns only the selected series value', () {
      Map<String, dynamic>? tooltip;
      final painter = _painter(
        TooltipTrigger.item,
        (data) => tooltip = data,
      );
      _paint(painter);

      expect(painter.hitTest(const Offset(80, 170)), isTrue);
      expect(tooltip?['values'], ['10']);
      expect(tooltip?['seriesNames'], ['Revenue']);
    });

    test('keyboard selection navigates categories in axis mode', () {
      Map<String, dynamic>? tooltip;
      final painter = _painter(
        TooltipTrigger.axis,
        (data) => tooltip = data,
      );
      _paint(painter);

      expect(painter.keyboardSelectionCount, 2);
      expect(painter.hitTestKeyboardSelection(1), isTrue);
      expect(tooltip?['label'], 'Item 2');
      expect(painter.hitTestKeyboardSelection(2), isFalse);
    });
    test('axis trigger groups all series for the selected category', () {
      Map<String, dynamic>? tooltip;
      final painter = _painter(
        TooltipTrigger.axis,
        (data) => tooltip = data,
      );
      _paint(painter);

      expect(painter.hitTest(const Offset(80, 170)), isTrue);
      expect(tooltip?['values'], ['10', '30']);
      expect(tooltip?['seriesNames'], ['Revenue', 'Expenses']);
    });
  });
}

BarChartPainter _painter(
  TooltipTrigger trigger,
  void Function(Map<String, dynamic>? data) onTooltip,
) {
  return BarChartPainter(
    config: BarChartConfig(
      series: [
        Series(
          type: ChartType.bar,
          name: 'Revenue',
          data: [10.0, 20.0],
          color: Colors.blue,
        ),
        Series(
          type: ChartType.bar,
          name: 'Expenses',
          data: [30.0, 40.0],
          color: Colors.red,
        ),
      ],
      tooltip: ChartTooltip(trigger: trigger),
    ),
    maxY: 100,
    startIndex: 0,
    endIndex: 1,
    progress: 1,
    onHover: (_, data) => onTooltip(data),
  );
}

void _paint(BarChartPainter painter) {
  final recorder = PictureRecorder();
  painter.paint(Canvas(recorder), const Size(300, 200));
  recorder.endRecording().dispose();
}
