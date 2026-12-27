import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/chart_scale.dart';
import 'package:tenun/charts/line/line_chart.dart';
import 'package:tenun/charts/line/line_config.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/core/series.dart';
import 'package:tenun_core/core/zoom/chart_zoom_viewport.dart';

void main() {
  test('line painter keeps missing samples as gaps and preserves zero', () {
    final config = LineChartConfig(
      series: [
        Series(
          type: ChartType.line,
          data: [0, null, 'invalid', double.nan, 2],
        ),
      ],
      showDots: false,
      showBelowArea: true,
    );
    final scale = ChartScale.fromValues(
      [0, 2],
      mode: ChartScaleMode.fixed,
    );
    final viewport = ChartZoomViewport(
      left: 50,
      top: 0,
      right: 340,
      bottom: 200,
      dataMinY: scale.min,
      dataMaxY: scale.max,
      dataLength: 5,
    );
    final painter = LineChartPainter(
      config: config,
      yScale: scale,
      startIndex: 0,
      endIndex: 4,
      progress: 1,
    );

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    painter.paint(canvas, const ui.Size(350, 220));
    recorder.endRecording().dispose();

    final zeroY = viewport.dataYToCanvasY(
      scale.min + (scale.scaleValue(0) - scale.min),
    );
    expect(painter.hitTest(ui.Offset(viewport.indexToCanvasX(0), zeroY)), isTrue);

    for (final missingIndex in [1, 2, 3]) {
      final missingX = viewport.indexToCanvasX(missingIndex);
      expect(
        painter.hitTest(ui.Offset(missingX, 100)),
        isFalse,
        reason: 'source index $missingIndex must not become a zero point',
      );
    }
  });
}
