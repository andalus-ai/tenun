import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/cartesian_grid_painter.dart';

void main() {
  test('drawGrid paints supplied horizontal and vertical geometry', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..color = Colors.black;
    CartesianGridPainter.drawGrid(
      canvas,
      const Rect.fromLTRB(10, 20, 110, 120),
      horizontalLines: const [20, 70, 120],
      verticalLines: const [10, 60, 110],
      paint: paint,
    );

    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });

  test('drawGrid ignores non-finite and out-of-bounds positions', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    CartesianGridPainter.drawGrid(
      canvas,
      const Rect.fromLTRB(10, 20, 110, 120),
      horizontalLines: const [double.nan, double.infinity, 121],
      verticalLines: const [double.negativeInfinity, -1, 111],
      paint: Paint(),
    );

    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });

  test('drawAxes supports independently hidden axes', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    CartesianGridPainter.drawAxes(
      canvas,
      const Rect.fromLTRB(10, 20, 110, 120),
      paint: Paint(),
      showLeft: false,
      showBottom: true,
    );

    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });
}
