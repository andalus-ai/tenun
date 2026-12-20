import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tenun/tenun.dart';
import 'package:tenun/charts/heatmap/simple_heatmap_chart.dart';

void main() {
  final start = DateTime.utc(2026, 12, 14);

  MonitoringMetric metric(List<(int day, int hour, double value)> values) =>
      MonitoringMetric(
        id: 'api.latency',
        name: 'API latency',
        value: values.isEmpty ? 0 : values.last.$3,
        unit: 's',
        updatedAt: start,
        samples: [
          for (final item in values)
            MetricSample(
              timestamp: start.add(
                Duration(days: item.$1, hours: item.$2),
              ),
              value: item.$3,
            ),
        ],
      );

  final range = MonitoringTimeRange(
    start: start,
    end: start.add(const Duration(days: 2)),
  );

  test('groups observations into UTC day and time buckets', () {
    final data = MonitoringHeatmapData.prepare(
      metric: metric([(0, 1, 0.1), (0, 1, 0.3), (1, 2, 0.2)]),
      timeRange: range,
      bucketsPerDay: 24,
    );

    expect(data.xLabels, hasLength(24));
    expect(data.yLabels, ['12-14', '12-15', '12-16']);
    expect(data.sampleCount, 3);
    expect(data.populatedBucketCount, 2);
    expect(data.displayUnit, 'ms');
    expect(data.cells.map((cell) => cell.value), [200, 200]);
  });

  test('supports count aggregation without metric unit scaling', () {
    final data = MonitoringHeatmapData.prepare(
      metric: metric([(0, 1, 0.1), (0, 1, 0.3), (0, 2, 0.2)]),
      timeRange: range,
      aggregation: MonitoringHeatmapAggregation.count,
    );

    expect(data.displayUnit, 'samples');
    expect(data.cells.map((cell) => cell.value), [2, 1]);
  });

  test('supports min, max, sum, and last aggregations', () {
    final source = metric([(0, 1, 0.1), (0, 1, 0.3)]);
    double value(MonitoringHeatmapAggregation aggregation) =>
        MonitoringHeatmapData.prepare(
          metric: source,
          timeRange: range,
          aggregation: aggregation,
        ).cells.single.value;

    expect(value(MonitoringHeatmapAggregation.min), 100);
    expect(value(MonitoringHeatmapAggregation.max), 300);
    expect(value(MonitoringHeatmapAggregation.sum), 400);
    expect(value(MonitoringHeatmapAggregation.last), 300);
  });

  test(
    'filters the selected UTC range inclusively and ignores non-finite values',
    () {
    final source = MonitoringMetric(
      id: 'metric',
      name: 'Metric',
      value: 1,
      updatedAt: start,
      samples: [
        MetricSample(
          timestamp: start.subtract(const Duration(seconds: 1)),
          value: 99,
        ),
        MetricSample(timestamp: start, value: 1),
        MetricSample(
          timestamp: start.add(const Duration(days: 2)),
          value: 2,
        ),
        MetricSample(
          timestamp: start.add(const Duration(days: 2, seconds: 1)),
          value: 88,
        ),
        MetricSample(
          timestamp: start.add(const Duration(hours: 1)),
          value: double.nan,
        ),
      ],
    );
    final data = MonitoringHeatmapData.prepare(
      metric: source,
      timeRange: range,
    );

    expect(data.sampleCount, 2);
    expect(data.cells.map((cell) => cell.value), [1000, 2000]);
  });

  test('bounds bucket resolution and range length', () {
    expect(
      () => MonitoringHeatmapData.prepare(
        metric: metric([(0, 1, 1)]),
        timeRange: range,
        bucketsPerDay: 97,
      ),
      throwsArgumentError,
    );
    expect(
      () => MonitoringHeatmapData.prepare(
        metric: metric([(0, 1, 1)]),
        timeRange: MonitoringTimeRange(
          start: start,
          end: start.add(const Duration(days: 31)),
        ),
      ),
      throwsArgumentError,
    );
  });

  testWidgets(
    'renders through the existing static heatmap renderer',
    (tester) async {
    final source = metric([(0, 1, 0.1), (1, 2, 0.2)]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeBucketHeatmap(
            metric: source,
            timeRange: range,
          ),
        ),
      ),
    );

    expect(find.byType(SimpleHeatmapChart), findsOneWidget);
    expect(find.text('API latency'), findsOneWidget);
    final chart = tester.widget<SimpleHeatmapChart>(
      find.byType(SimpleHeatmapChart),
    );
    expect(chart.animationDuration, Duration.zero);
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
  });

  testWidgets(
    'renders the existing empty heatmap state for empty windows',
    (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeBucketHeatmap(
            metric: metric([]),
            timeRange: range,
          ),
        ),
      ),
    );

    expect(find.byType(SimpleHeatmapChart), findsOneWidget);
    expect(find.text('No samples in selected time range'), findsOneWidget);
  });
}
