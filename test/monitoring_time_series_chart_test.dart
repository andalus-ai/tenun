import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/tenun.dart';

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

  testWidgets('reports active points using original history samples', (
    tester,
  ) async {
    MonitoringHistoryPoint? active;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: metric(values: [10, 20, 30], unit: 'ms'),
            showTooltip: false,
            onActivePointChanged: (point) => active = point,
          ),
        ),
      ),
    );

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    await gesture.moveTo(tester.getCenter(find.byType(SimpleLineChart)));
    expect(active?.sample.value, 20);
    expect(active?.sourceIndex, 1);

    await gesture.moveTo(const Offset(-20, -20));
    expect(active, isNull);
    await gesture.removePointer();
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

  testWidgets('preserves overlay order for equal timestamps', (tester) async {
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

    final chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
    expect(chart.series[1].points.map((point) => point.value), [100, 200, 300]);
  });

  test('rejects non-finite overlay values', () {
    expect(
      () => MonitoringSeriesOverlay(name: 'P99', values: [1, double.nan]),
      throwsArgumentError,
    );
  });

  test('builds a previous-period range with the same duration', () {
    final range = MonitoringTimeRange.fromPreset(
      MonitoringTimeRangePreset.lastHour,
      end: base.add(const Duration(hours: 3)),
    );

    expect(range.duration, const Duration(hours: 1));
    expect(range.previousPeriod.start, base.add(const Duration(hours: 1)));
    expect(range.previousPeriod.end, base.add(const Duration(hours: 2)));
  });

  test('filters samples inclusively to the selected time range', () {
    final values = samples([5, 10, 15, 20]);
    final range = MonitoringTimeRange(
      start: base.add(const Duration(minutes: 1)),
      end: base.add(const Duration(minutes: 2)),
    );

    final selected = MonitoringHistoryReducer.selectAndDownsample(
      samples: values,
      range: range,
    );

    expect(selected.map((point) => point.sample.value), [10, 15]);
  });

  test('downsampling is bounded and retains endpoints and local extrema', () {
    final values = [
      for (var index = 0; index < 1000; index++)
        MetricSample(
          timestamp: base.add(Duration(seconds: index)),
          value: index == 503 ? 10000 : (index % 17).toDouble(),
        ),
    ];

    final reduced = MonitoringHistoryReducer.selectAndDownsample(
      samples: values,
      maxPoints: 40,
    );

    expect(reduced.length, lessThanOrEqualTo(40));
    expect(reduced.first.sample.timestamp, values.first.timestamp);
    expect(reduced.last.sample.timestamp, values.last.timestamp);
    expect(reduced.any((point) => point.sample.value == 10000), isTrue);
  });

  test('aligns previous-period values by elapsed-time interpolation', () {
    final currentRange = MonitoringTimeRange(
      start: base,
      end: base.add(const Duration(minutes: 10)),
    );
    final current = [
      MetricSample(timestamp: base.add(const Duration(minutes: 2)), value: 2),
      MetricSample(timestamp: base.add(const Duration(minutes: 5)), value: 5),
      MetricSample(timestamp: base.add(const Duration(minutes: 8)), value: 8),
    ];
    final previous = [
      MetricSample(
        timestamp: base.subtract(const Duration(minutes: 10)),
        value: 0,
      ),
      MetricSample(timestamp: base, value: 100),
    ];

    final aligned = MonitoringHistoryComparison.align(
      currentSamples: current,
      previousSamples: previous,
      currentRange: currentRange,
    );

    expect(aligned, [20, 50, 80]);
  });

  testWidgets('filters chart samples to the selected time range', (
    tester,
  ) async {
    final rangedMetric = metric(values: [10, 20, 30, 40]);
    final range = MonitoringTimeRange(
      start: base.add(const Duration(minutes: 1)),
      end: base.add(const Duration(minutes: 2)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: rangedMetric,
            timeRange: range,
            showTooltip: false,
          ),
        ),
      ),
    );

    final chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
    expect(chart.series.first.points.map((point) => point.value), [20, 30]);
  });

  testWidgets('renders previous-period comparison when supplied', (
    tester,
  ) async {
    final rangedMetric = metric(values: [2, 5, 8]);
    final range = MonitoringTimeRange(
      start: base,
      end: base.add(const Duration(minutes: 10)),
    );
    final previous = [
      MetricSample(
        timestamp: base.subtract(const Duration(minutes: 10)),
        value: 0,
      ),
      MetricSample(timestamp: base, value: 100),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: rangedMetric,
            timeRange: range,
            previousPeriodSamples: previous,
            showPreviousPeriod: true,
            showTooltip: false,
          ),
        ),
      ),
    );

    final chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
    expect(chart.series.last.name, 'Previous period');
    expect(chart.series.last.points.map((point) => point.value), [0, 10, 20]);
  });

  testWidgets('time-range selector emits controlled preset changes', (
    tester,
  ) async {
    MonitoringTimeRangePreset? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeRangeSelector(
            selected: MonitoringTimeRangePreset.lastHour,
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, '24h'));
    expect(selected, MonitoringTimeRangePreset.last24Hours);
  });

  testWidgets('keeps supplied overlays aligned after range filtering', (
    tester,
  ) async {
    final rangedMetric = metric(values: [10, 20, 30, 40]);
    final range = MonitoringTimeRange(
      start: base.add(const Duration(minutes: 1)),
      end: base.add(const Duration(minutes: 2)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: rangedMetric,
            timeRange: range,
            overlays: [
              MonitoringSeriesOverlay(
                name: 'P95',
                values: [100, 200, 300, 400],
              ),
            ],
            showTooltip: false,
          ),
        ),
      ),
    );

    final chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
    expect(chart.series[1].points.map((point) => point.value), [200, 300]);
  });

  test('prepared history is reusable only for its exact source snapshot', () {
    final source = metric(values: [1, 2, 3]);
    final range = MonitoringTimeRange(
      start: base,
      end: base.add(const Duration(minutes: 2)),
    );
    final prepared = MonitoringHistoryReducer.prepare(
      metric: source,
      range: range,
      maxPoints: 20,
    );

    expect(
      prepared.matches(metric: source, range: range, maxPoints: 20),
      isTrue,
    );
    expect(
      prepared.matches(
        metric: metric(values: [1, 2, 3]),
        range: range,
        maxPoints: 20,
      ),
      isFalse,
    );
    expect(
      prepared.matches(metric: source, range: range, maxPoints: 40),
      isFalse,
    );
  });

  testWidgets('keeps percentile overlays aligned after downsampling', (
    tester,
  ) async {
    final source = metric(
      values: [for (var index = 0; index < 100; index++) index.toDouble()],
      unit: 'ms',
    );
    final overlay = MonitoringSeriesOverlay(
      name: 'P95',
      values: [for (var index = 0; index < 100; index++) index * 10.0],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: source,
            overlays: [overlay],
            maxPoints: 20,
            showTooltip: false,
          ),
        ),
      ),
    );

    final chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
    expect(chart.series.first.points.length, lessThanOrEqualTo(20));
    for (var index = 0; index < chart.series.first.points.length; index++) {
      expect(
        chart.series[1].points[index].value,
        closeTo(chart.series.first.points[index].value! * 10, 1e-8),
      );
    }
  });

  testWidgets('renders from a matching prepared history snapshot', (
    tester,
  ) async {
    final source = metric(values: [1, 2, 3]);
    final range = MonitoringTimeRange(
      start: base,
      end: base.add(const Duration(minutes: 2)),
    );
    final prepared = MonitoringHistoryReducer.prepare(
      metric: source,
      range: range,
      maxPoints: 240,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: source,
            timeRange: range,
            historySnapshot: prepared,
            showTooltip: false,
          ),
        ),
      ),
    );

    final chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
    expect(chart.series.first.points, hasLength(3));
  });

  testWidgets(
    'renders revisioned rolling-window snapshots through Lite line chart',
    (tester) async {
      final window = MonitoringMetricWindow(capacity: 3);
      window.appendAll([
        MetricSample(timestamp: base, value: 0.18),
        MetricSample(
          timestamp: base.add(const Duration(minutes: 1)),
          value: 0.20,
        ),
        MetricSample(
          timestamp: base.add(const Duration(minutes: 2)),
          value: 0.22,
        ),
      ]);

      final firstSnapshot = window.snapshot;
      expect(identical(firstSnapshot, window.snapshot), isTrue);
      expect(firstSnapshot.revision, 1);

      Widget buildChart(MonitoringMetricWindowSnapshot snapshot) {
        return MaterialApp(
          home: Scaffold(
            body: MonitoringTimeSeriesChart(
              metric: snapshot.toMetric(
                baseMetric: metric(values: [0.18], unit: 's'),
              ),
              showTooltip: false,
            ),
          ),
        );
      }

      await tester.pumpWidget(buildChart(firstSnapshot));
      var chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
      expect(chart.series.first.points.map((point) => point.value), [
        180,
        200,
        220,
      ]);

      window.append(
        MetricSample(
          timestamp: base.add(const Duration(minutes: 3)),
          value: 0.24,
        ),
      );
      final secondSnapshot = window.snapshot;
      expect(secondSnapshot.revision, 2);
      expect(identical(firstSnapshot, secondSnapshot), isFalse);
      expect(firstSnapshot.samples, hasLength(3));

      await tester.pumpWidget(buildChart(secondSnapshot));
      chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
      expect(chart.series.first.points.map((point) => point.value), [
        200,
        220,
        240,
      ]);
    },
  );
  testWidgets('keeps missing percentile overlay samples as explicit gaps', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonitoringTimeSeriesChart(
            metric: metric(values: [10, 20, 15], unit: 'ms'),
            overlays: [
              MonitoringSeriesOverlay(
                name: 'P95',
                values: [12, null, 18],
              ),
            ],
            showTooltip: false,
          ),
        ),
      ),
    );

    final chart = tester.widget<SimpleLineChart>(find.byType(SimpleLineChart));
    expect(chart.series[1].points.map((point) => point.value), [12, null, 18]);
    expect(tester.takeException(), isNull);
  });

}
