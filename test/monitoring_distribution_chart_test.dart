import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:tenun/tenun.dart';

void main() {
  final base = DateTime.utc(2026, 12, 20, 10);

  MonitoringMetric metric({required List<double> values, String? unit}) =>
      MonitoringMetric(
        id: 'api.latency',
        name: 'API latency',
        value: values.isEmpty ? 0 : values.last,
        unit: unit,
        updatedAt: base,
        samples: [
          for (var index = 0; index < values.length; index++)
            MetricSample(
              timestamp: base.add(Duration(minutes: index)),
              value: values[index],
            ),
        ],
      );

  test('bins all finite samples and preserves the sample count', () {
    final result = MonitoringDistributionData.prepare(
      metric: metric(values: [1, 2, 3, 4, 5]),
      binCount: 4,
    );

    expect(result.sampleCount, 5);
    expect(result.bins, hasLength(4));
    expect(result.bins.fold<int>(0, (sum, bin) => sum + bin.count), 5);
    expect(result.min, lessThan(1));
    expect(result.max, greaterThan(5));
  });

  test('scales latency seconds to milliseconds before binning', () {
    final result = MonitoringDistributionData.prepare(
      metric: metric(values: [0.18, 0.19, 0.22], unit: 's'),
      binCount: 3,
    );

    expect(result.displayUnit, 'ms');
    expect(result.min, lessThan(180));
    expect(result.max, greaterThan(220));
    expect(result.sampleCount, 3);
  });

  test('filters samples inclusively to the selected UTC range', () {
    final range = MonitoringTimeRange(
      start: base.add(const Duration(minutes: 1)),
      end: base.add(const Duration(minutes: 2)),
    );
    final result = MonitoringDistributionData.prepare(
      metric: metric(values: [10, 20, 30, 40]),
      range: range,
      binCount: 2,
    );

    expect(result.sampleCount, 2);
    expect(result.bins.fold<int>(0, (sum, bin) => sum + bin.count), 2);
  });

  test('handles constant-valued samples without a zero-width domain', () {
    final result = MonitoringDistributionData.prepare(
      metric: metric(values: [5, 5, 5]),
      binCount: 5,
    );

    expect(result.min, lessThan(5));
    expect(result.max, greaterThan(5));
    expect(result.bins.fold<int>(0, (sum, bin) => sum + bin.count), 3);
  });

  test('rejects bin counts outside the supported bound', () {
    expect(
      () => MonitoringDistributionData.prepare(
        metric: metric(values: [1, 2]),
        binCount: 101,
      ),
      throwsArgumentError,
    );
  });

  testWidgets('renders with the existing static SimpleBarChart', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringDistributionChart(
            metric: metric(values: [0.18, 0.19, 0.22], unit: 's'),
            binCount: 3,
          ),
        ),
      ),
    );

    expect(find.byType(SimpleBarChart), findsOneWidget);
    expect(find.text('API latency'), findsOneWidget);
    expect(find.text('ms'), findsOneWidget);
    final chart = tester.widget<SimpleBarChart>(find.byType(SimpleBarChart));
    expect(chart.animationDuration, Duration.zero);
  });

  testWidgets('renders an empty state without creating a chart', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringDistributionChart(metric: metric(values: [])),
        ),
      ),
    );

    expect(find.text('No distribution samples'), findsOneWidget);
    expect(find.byType(SimpleBarChart), findsNothing);
  });
}
