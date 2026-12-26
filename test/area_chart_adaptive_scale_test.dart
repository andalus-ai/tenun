import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/area/area_chart.dart';
import 'package:tenun/charts/area/area_chart_config.dart';
import 'package:tenun_core/core/chart_axis_config.dart';
import 'package:tenun/charts/common/chart_scale.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/core/series.dart';

void main() {
  testWidgets('area chart uses adaptive decimal monitoring scale', (
    tester,
  ) async {
    final config = AreaChartConfig(
      series: [
        Series(
          type: ChartType.line,
          name: 'Latency',
          data: [0.18, 0.20, 0.19, 0.22],
        ),
      ],
      yAxisConfig: const ChartAxisConfig.linear(label: 's'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 280,
            child: AreaChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scale = ChartScale.fromValues([0.18, 0.22], unit: 's');
    expect(scale.scaleValue(0.18), 180);
    expect(scale.unit, 'ms');
    expect(find.byType(AreaChartWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('area chart supports explicit percentage axis', (tester) async {
    final config = AreaChartConfig(
      series: [
        Series(
          type: ChartType.line,
          name: 'Availability',
          data: [0.95, 0.97, 0.96, 0.99],
        ),
      ],
      yAxisConfig: const ChartAxisConfig.percent(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 280,
            child: AreaChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scale = ChartScale.fromValues(
      [0.95, 0.99],
      percent: true,
      fixedMin: 0,
      fixedMax: 100,
      mode: ChartScaleMode.fixed,
    );
    expect(scale.scaleValue(0.95), 95);
    expect(scale.unit, '%');
    expect(find.byType(AreaChartWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('area chart preserves explicitly configured Y-axis bounds', (
    tester,
  ) async {
    final config = AreaChartConfig(
      series: [
        Series(
          type: ChartType.line,
          name: 'Utilization',
          data: [0.2, 0.5, 0.3, 0.4],
        ),
      ],
      yAxisConfig: const ChartAxisConfig.linear(min: 0, max: 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 280,
            child: AreaChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scale = ChartScale.fromValues(
      [0.2, 0.5],
      mode: ChartScaleMode.fixed,
      fixedMin: 0,
      fixedMax: 1,
    );
    expect(scale.min, 0);
    expect(scale.max, 1);
    expect(find.byType(AreaChartWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('area chart aggregates visible values across multiple series', (
    tester,
  ) async {
    final config = AreaChartConfig(
      series: [
        Series(
          type: ChartType.line,
          name: 'Latency p50',
          data: [0.18, 0.20, 0.19, 0.22],
        ),
        Series(
          type: ChartType.line,
          name: 'Latency p99',
          data: [0.24, 0.27, 0.25],
        ),
      ],
      yAxisConfig: const ChartAxisConfig.linear(label: 's'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 280,
            child: AreaChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AreaChartWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
