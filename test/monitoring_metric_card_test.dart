import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/tenun.dart';
import 'package:tenun_core/core/monitoring_metric.dart';

void main() {
  Widget harness(MonitoringMetric metric, {bool compact = false}) {
    return MaterialApp(
      home: Scaffold(
        body: MonitoringMetricCard(metric: metric, compact: compact),
      ),
    );
  }

  final updatedAt = DateTime.utc(2026, 12, 20);

  testWidgets('renders value, unit, status and trend', (tester) async {
    final metric = MonitoringMetric(
      id: 'api.latency',
      name: 'API latency',
      value: 125.5,
      previousValue: 100,
      unit: 'ms',
      updatedAt: updatedAt,
      thresholds: MetricThresholds(warningHigh: 100, criticalHigh: 200),
      description: 'Request latency at p95',
    );

    await tester.pumpWidget(harness(metric));

    expect(find.text('API latency'), findsOneWidget);
    expect(find.text('125.5 ms'), findsOneWidget);
    expect(find.text('Warning'), findsOneWidget);
    expect(find.text('Increasing 25.5% vs previous'), findsOneWidget);
    expect(find.text('Request latency at p95'), findsOneWidget);
  });

  testWidgets('does not infer health when thresholds are absent', (
    tester,
  ) async {
    final metric = MonitoringMetric(
      id: 'queue.depth',
      name: 'Queue depth',
      value: 12,
      updatedAt: updatedAt,
    );

    await tester.pumpWidget(harness(metric));

    expect(find.text('Unknown'), findsOneWidget);
    expect(find.text('Healthy'), findsNothing);
    expect(find.text('No previous value'), findsNothing);
  });

  testWidgets('supports currency prefix and compact presentation', (
    tester,
  ) async {
    final metric = MonitoringMetric(
      id: 'revenue',
      name: 'Revenue',
      value: 1200,
      unit: r'$',
      updatedAt: updatedAt,
      thresholds: MetricThresholds(warningHigh: 1000),
    );

    await tester.pumpWidget(harness(metric, compact: true));

    expect(find.text(r'$1200.0'), findsOneWidget);
    expect(find.text('Warning'), findsOneWidget);
  });

  testWidgets('exposes value, status and trend in semantics', (tester) async {
    final metric = MonitoringMetric(
      id: 'api.latency',
      name: 'API latency',
      value: 12.5,
      previousValue: 10,
      unit: 'ms',
      updatedAt: updatedAt,
    );

    await tester.pumpWidget(harness(metric));

    final semantics = tester.getSemantics(find.byType(MonitoringMetricCard));
    expect(semantics.label, contains('API latency, 12.5 ms, status Unknown.'));
    expect(semantics.label, contains('Increasing 25.0% vs previous'));
  });

  testWidgets('uses neutral trend styling for domain-dependent direction', (
    tester,
  ) async {
    final metric = MonitoringMetric(
      id: 'revenue',
      name: 'Revenue',
      value: 110,
      previousValue: 100,
      updatedAt: updatedAt,
      thresholds: MetricThresholds(warningHigh: 200),
    );

    await tester.pumpWidget(harness(metric));

    final trendText = tester.widget<Text>(
      find.text('Increasing 10.0% vs previous'),
    );
    expect(trendText.style?.color, ThemeData().colorScheme.onSurfaceVariant);
  });
}
