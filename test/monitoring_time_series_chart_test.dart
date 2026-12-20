import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/tenun.dart';
import 'package:tenun_core/core/monitoring_metric.dart';

void main() {
  final base = DateTime.utc(2026, 12, 20, 10);

  List<MetricSample> samples(List<double> values) => [
    for (var i = 0; i < values.length; i++)
      MetricSample(
        timestamp: base.add(Duration(minutes: i)),
        value: values[i],
      ),
  ];

  MonitoringMetric metric({
    required List<double> values,
    String? unit,
    MetricThresholds? thresholds,
  }) => MonitoringMetric(
    id: 'api.latency',
    name: 'API latency',
    value: values.last,
    unit: unit,
    updatedAt: base.add(Duration(minutes: values.length)),
    thresholds: thresholds,
    samples: samples(values),
  );

  test('scales seconds to milliseconds and preserves fractional values', () {
    final scale = MonitoringChartScale.resolve(unit: 's', values: [0.18, 0.22]);
    expect(scale.displayUnit, 'ms');
    expect(scale.scale(0.18), 180);
  });

  test('scales fractional percentages to percent', () {
    final scale = MonitoringChartScale.resolve(unit: '%', values: [0.12, 0.35]);
    expect(scale.scale(0.12), 12);
    expect(scale.displayUnit, '%');
  });

  test('scales signed fractional percentages consistently', () {
    final scale = MonitoringChartScale.resolve(unit: '%', values: [-0.2, 0.4]);

    expect(scale.scale(-0.2), -20);
    expect(scale.scale(0.4), 40);
    expect(scale.displayUnit, '%');
  });

  test('uses a padded non-zero range for latency data', () {
    final scale = MonitoringChartScale.resolve(unit: 's', values: [0.18, 0.22]);
    final range = scale.range;
    expect(range.min, lessThan(180));
    expect(range.max, greaterThan(220));
    expect(range.min, greaterThan(0));
  });

  testWidgets(
    'renders historical chart with scaled unit and existing line renderer',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MonitoringTimeSeriesChart(
              metric: metric(
                values: [0.18, 0.22, 0.19],
                unit: 's',
                thresholds: MetricThresholds(
                  warningHigh: 0.2,
                  criticalHigh: 0.3,
                ),
              ),
              showTooltip: false,
            ),
          ),
        ),
      );
      expect(find.text('API latency'), findsOneWidget);
      expect(find.text('ms'), findsOneWidget);
      expect(find.byType(SimpleLineChart), findsOneWidget);
      final chart = tester.widget<SimpleLineChart>(
        find.byType(SimpleLineChart),
      );
      expect(chart.referenceLines.length, 2);
      expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    },
  );

  testWidgets('renders empty state when no history is supplied', (
    tester,
  ) async {
    final empty = MonitoringMetric(
      id: 'empty',
      name: 'Empty metric',
      value: 0,
      updatedAt: base,
      samples: const [],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MonitoringTimeSeriesChart(metric: empty)),
      ),
    );
    expect(find.text('No historical samples'), findsOneWidget);
    expect(find.byType(SimpleLineChart), findsNothing);
  });

  testWidgets('accepts explicit percentile overlays and moving average', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: metric(values: [10, 20, 15], unit: 'ms'),
            overlays: [
              MonitoringSeriesOverlay(name: 'P95', values: [12, 24, 18]),
            ],
            showMovingAverage: true,
            showMinMax: true,
            showTooltip: false,
          ),
        ),
      ),
    );
    expect(find.byType(SimpleLineChart), findsOneWidget);
  });

  testWidgets('keeps overlays aligned after sorting timestamps', (
    tester,
  ) async {
    final unsorted = MonitoringMetric(
      id: 'latency',
      name: 'Latency',
      value: 30,
      unit: 'ms',
      updatedAt: base,
      samples: [
        MetricSample(
          timestamp: base.add(const Duration(minutes: 2)),
          value: 30,
        ),
        MetricSample(timestamp: base, value: 10),
        MetricSample(
          timestamp: base.add(const Duration(minutes: 1)),
          value: 20,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: unsorted,
            overlays: [
              MonitoringSeriesOverlay(name: 'P95', values: [300, 100, 200]),
            ],
            showTooltip: false,
          ),
        ),
      ),
    );

    final chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
    expect(chart.series[1].points.map((point) => point.value), [100, 200, 300]);
  });

  testWidgets('preserves overlay order for equal timestamps', (
    tester,
  ) async {
    final duplicateTimestamps = MonitoringMetric(
      id: 'latency',
      name: 'Latency',
      value: 30,
      unit: 'ms',
      updatedAt: base,
      samples: [
        MetricSample(
          timestamp: base.add(const Duration(minutes: 1)),
          value: 20,
        ),
        MetricSample(
          timestamp: base.add(const Duration(minutes: 1)),
          value: 30,
        ),
        MetricSample(timestamp: base, value: 10),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: duplicateTimestamps,
            overlays: [
              MonitoringSeriesOverlay(name: 'P95', values: [200, 300, 100]),
            ],
            showTooltip: false,
          ),
        ),
      ),
    );

    final chart = tester.widget<SimpleLineChart>(
      find.byType(SimpleLineChart),
    );
    expect(
      chart.series[1].points.map((point) => point.value),
      [100, 200, 300],
    );
  });

  test('rejects non-finite overlay values', () {
    expect(
      () => MonitoringSeriesOverlay(name: 'P99', values: [1, double.nan]),
      throwsArgumentError,
    );
  });
}
