import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/area/area_chart.dart';
import 'package:tenun/charts/area/area_chart_config.dart';
import 'package:tenun_core/core/chart_axis_config.dart';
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

    // Values are presented in milliseconds instead of rounding to zero.
    expect(find.text('180'), findsOneWidget);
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

    expect(find.text('%'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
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

    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
