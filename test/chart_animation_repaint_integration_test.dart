import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/bar/bar_chart.dart';
import 'package:tenun/charts/bar/bar_config.dart';
import 'package:tenun/charts/line/line_chart.dart';
import 'package:tenun/charts/line/line_config.dart';
import 'package:tenun_core/core/chart_animation_system.dart';

void main() {
  testWidgets('bar chart defaults to the static path', (tester) async {
    const config = BarChartConfig(series: []);
    const chart = BarChartWidget(config: config);

    expect(chart.animationPreset.type, ChartAnimationType.none);

    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: BarChartWidget(config: config),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
  });

  testWidgets('bar chart animation is opt-in and painter driven', (
    tester,
  ) async {
    const config = BarChartConfig(series: []);
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: BarChartWidget(
            config: config,
            animationPreset: ChartAnimationPreset.grow,
          ),
        ),
      ),
    );

    final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
    final painter = paints
        .map((paint) => paint.painter)
        .whereType<BarChartPainter>()
        .first;
    expect(painter.repaintAnimation, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('line chart defaults to static and supports opt-in repaint', (
    tester,
  ) async {
    const config = LineChartConfig(series: []);
    const chart = LineChartWidget(config: config);
    expect(chart.animationPreset.type, ChartAnimationType.none);

    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: LineChartWidget(
            config: config,
            animationPreset: ChartAnimationPreset.draw,
          ),
        ),
      ),
    );

    final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
    final painter = paints
        .map((paint) => paint.painter)
        .whereType<LineChartPainter>()
        .first;
    expect(painter.repaintAnimation, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
