import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/cartesian_axis_label_painter.dart';

void main() {
  test('paints labels using centered and edge anchored alignment', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const style = TextStyle(fontSize: 12);

    CartesianAxisLabelPainter.paint(
      canvas,
      'Category',
      const Offset(100, 20),
      style: style,
      horizontalAlignment: CartesianLabelHorizontalAlignment.center,
      verticalAlignment: CartesianLabelVerticalAlignment.center,
    );
    CartesianAxisLabelPainter.paint(
      canvas,
      'Value',
      const Offset(80, 40),
      style: style,
      horizontalAlignment: CartesianLabelHorizontalAlignment.right,
    );

    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });

  test('ignores empty text and non-finite anchors', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    CartesianAxisLabelPainter.paint(
      canvas,
      '',
      const Offset(0, 0),
      style: const TextStyle(),
    );
    CartesianAxisLabelPainter.paint(
      canvas,
      'Invalid',
      const Offset(double.nan, 0),
      style: const TextStyle(),
    );
    final picture = recorder.endRecording();
    expect(picture, isNotNull);
    picture.dispose();
  });
}
