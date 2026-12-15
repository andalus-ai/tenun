import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/area/area_chart.dart';
import 'package:tenun/charts/area/area_chart_config.dart';
import 'package:tenun_core/core/chart_animation_system.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/core/series.dart';

void main() {
  AreaChartConfig buildConfig() => AreaChartConfig(
    series: [
      Series(
        type: ChartType.line,
        name: 'Revenue',
        data: [12, 18, 15, 24, 22],
      ),
    ],
  );

  testWidgets('area chart defaults to static rendering', (tester) async {
    final config = buildConfig();
    final chart = AreaChartWidget(config: config);

    expect(chart.animationPreset.type, ChartAnimationType.none);

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 420,
          height: 260,
          child: chart,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('area chart animation is opt-in and painter driven', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 420,
          height: 260,
          child: AreaChartWidget(
            config: buildConfig(),
            animationPreset: ChartAnimationPreset.draw,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('area chart pauses and resumes with TickerMode', (tester) async {
    final config = buildConfig();
    Widget buildChart(bool tickerEnabled) => MaterialApp(
      home: TickerMode(
        enabled: tickerEnabled,
        child: SizedBox(
          width: 420,
          height: 260,
          child: AreaChartWidget(
            config: config,
            animationPreset: ChartAnimationPreset.draw,
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildChart(false));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(buildChart(true));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('area chart supports switching animation off', (tester) async {
    final config = buildConfig();
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 420,
          height: 260,
          child: AreaChartWidget(
            config: config,
            animationPreset: ChartAnimationPreset.draw,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 420,
          height: 260,
          child: AreaChartWidget(config: config),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
