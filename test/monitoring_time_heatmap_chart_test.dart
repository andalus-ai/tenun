import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/heatmap/simple_heatmap_chart.dart';
import 'package:tenun/tenun.dart';

void main() {
  final start = DateTime.utc(2026, 12, 20);

  MonitoringMetric metric(
    List<(DateTime, double)> observations, {
    String? unit,
  }) => MonitoringMetric(
    id: 'api.latency',
    name: 'API latency',
    value: observations.isEmpty || !observations.last.$2.isFinite
        ? 0
        : observations.last.$2,
    unit: unit,
    updatedAt: start,
    samples: [
      for (final observation in observations)
        MetricSample(timestamp: observation.$1, value: observation.$2),
    ],
  );

  test('aggregates observations into day/hour cells', () {
    final source = metric([
      (start.add(const Duration(hours: 2, minutes: 1)), 10),
      (start.add(const Duration(hours: 2, minutes: 30)), 20),
      (start.add(const Duration(days: 1, hours: 3)), 30),
    ]);
    final data = MonitoringTimeHeatmapData.prepare(metric: source);

    expect(data.sampleCount, 3);
    expect(data.xLabels, ['12/20', '12/21']);
    expect(data.yLabels, hasLength(24));
    expect(data.cells, hasLength(2));
    expect(data.cells.first.value, 15);
    expect(data.cells.first.label, '2 samples');
    expect(data.cells.last.value, 30);
  });

  test('supports minimum, maximum, and last chronological aggregation', () {
    final source = metric([
      (start.add(const Duration(hours: 4, minutes: 40)), 30),
      (start.add(const Duration(hours: 4, minutes: 10)), 10),
      (start.add(const Duration(hours: 4, minutes: 20)), 20),
    ]);

    expect(
      MonitoringTimeHeatmapData.prepare(
        metric: source,
        aggregation: MonitoringHeatmapAggregation.min,
      ).cells.single.value,
      10,
    );
    expect(
      MonitoringTimeHeatmapData.prepare(
        metric: source,
        aggregation: MonitoringHeatmapAggregation.max,
      ).cells.single.value,
      30,
    );
    expect(
      MonitoringTimeHeatmapData.prepare(
        metric: source,
        aggregation: MonitoringHeatmapAggregation.last,
      ).cells.single.value,
      30,
    );
  });

  test('scales seconds to milliseconds before generating cells', () {
    final source = metric([
      (start.add(const Duration(hours: 1)), 0.18),
      (start.add(const Duration(hours: 2)), 0.22),
    ], unit: 's');
    final data = MonitoringTimeHeatmapData.prepare(metric: source);

    expect(data.displayUnit, 'ms');
    expect(data.cells.map((cell) => cell.value), [180, 220]);
  });

  test('filters samples inclusively to the selected UTC range', () {
    final source = metric([
      (start, 1),
      (start.add(const Duration(hours: 1)), 2),
      (start.add(const Duration(hours: 2)), 3),
    ]);
    final range = MonitoringTimeRange(
      start: start,
      end: start.add(const Duration(hours: 1)),
    );
    final data = MonitoringTimeHeatmapData.prepare(
      metric: source,
      range: range,
    );

    expect(data.sampleCount, 2);
    expect(data.cells.map((cell) => cell.value), [1, 2]);
  });

  test('rejects non-finite observations and returns an empty snapshot for empty samples', () {
    expect(
      () => MetricSample(timestamp: start, value: double.nan),
      throwsArgumentError,
    );
    expect(
      () => MetricSample(
        timestamp: start.add(const Duration(hours: 1)),
        value: double.infinity,
      ),
      throwsArgumentError,
    );
    final data = MonitoringTimeHeatmapData.prepare(metric: metric([]));

    expect(data.sampleCount, 0);
    expect(data.cells, isEmpty);
    expect(data.xLabels, isEmpty);
  });

  test('bounds the number of rendered days', () {
    final source = metric([
      (start, 1),
      (start.add(const Duration(days: 2)), 2),
    ]);

    expect(
      () => MonitoringTimeHeatmapData.prepare(metric: source, maxDays: 2),
      throwsArgumentError,
    );
  });

  testWidgets('uses the existing heatmap with static rendering', (
    tester,
  ) async {
    final source = metric([
      (start.add(const Duration(hours: 1)), 0.18),
      (start.add(const Duration(hours: 2)), 0.22),
    ], unit: 's');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MonitoringTimeHeatmapChart(metric: source)),
      ),
    );

    expect(find.byType(SimpleHeatmapChart), findsOneWidget);
    expect(find.text('API latency'), findsOneWidget);
    expect(find.text('ms'), findsOneWidget);
    final chart = tester.widget<SimpleHeatmapChart>(
      find.byType(SimpleHeatmapChart),
    );
    expect(chart.animationDuration, Duration.zero);
  });

  testWidgets('renders an empty state without creating a heatmap', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeHeatmapChart(
            metric: metric([]),
          ),
        ),
      ),
    );

    expect(find.text('No heatmap samples'), findsOneWidget);
    expect(find.byType(SimpleHeatmapChart), findsNothing);
  });
}
