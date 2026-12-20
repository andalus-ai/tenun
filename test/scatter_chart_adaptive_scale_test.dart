import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/scatter/scatter_chart.dart';
import 'package:tenun/charts/scatter/scatter_config.dart';
import 'package:tenun_core/core/chart_axis_config.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/core/series.dart';

void main() {
  testWidgets('scatter chart renders small second values in milliseconds', (
    tester,
  ) async {
    final config = ScatterChartConfig(
      series: [
        Series(
          type: ChartType.scatter,
          name: 'Latency',
          data: [
            {'x': 1.0, 'y': 0.18},
            {'x': 2.0, 'y': 0.20},
            {'x': 3.0, 'y': 0.22},
          ],
        ),
      ],
      maxX: 4,
      yAxisConfig: const ChartAxisConfig.linear(label: 's'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 460,
            height: 420,
            child: ScatterChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ms'), findsOneWidget);
    expect(find.text('180'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scatter chart supports explicitly configured percent axis', (
    tester,
  ) async {
    final config = ScatterChartConfig(
      series: [
        Series(
          type: ChartType.scatter,
          name: 'Availability',
          data: [
            {'x': 1.0, 'y': 0.95},
            {'x': 2.0, 'y': 0.97},
            {'x': 3.0, 'y': 0.99},
          ],
        ),
      ],
      maxX: 4,
      yAxisConfig: const ChartAxisConfig(
        scaleType: AxisScaleType.percent,
        tickCount: 5,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 460,
            height: 420,
            child: ScatterChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('%'), findsOneWidget);
    expect(find.text('95'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scatter chart preserves explicit raw Y-axis bounds', (
    tester,
  ) async {
    final config = ScatterChartConfig(
      series: [
        Series(
          type: ChartType.scatter,
          data: [
            {'x': 1.0, 'y': -10.0},
            {'x': 2.0, 'y': 0.0},
            {'x': 3.0, 'y': 10.0},
          ],
        ),
      ],
      maxX: 4,
      minY: -20,
      maxY: 20,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 460,
            height: 420,
            child: ScatterChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('-20'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
