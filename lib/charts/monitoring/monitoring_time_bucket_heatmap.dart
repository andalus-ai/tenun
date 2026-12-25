import 'package:material_ui/material_ui.dart';
import 'package:tenun_core/core/monitoring_metric.dart';

import '../heatmap/simple_heatmap_chart.dart';
import 'monitoring_chart_scale.dart';
import 'monitoring_history.dart';

/// Aggregation applied to observations that fall in the same time bucket.
enum MonitoringHeatmapAggregation { mean, min, max, sum, count, last }

/// Immutable, bounded day-by-time matrix derived from a metric snapshot.
class MonitoringHeatmapData {
  final List<String> xLabels;
  final List<String> yLabels;
  final List<SimpleHeatmapCell> cells;
  final int sampleCount;
  final int populatedBucketCount;
  final String? displayUnit;

  MonitoringHeatmapData._({
    required List<String> xLabels,
    required List<String> yLabels,
    required List<SimpleHeatmapCell> cells,
    required this.sampleCount,
    required this.populatedBucketCount,
    required this.displayUnit,
  }) : xLabels = List.unmodifiable(xLabels),
       yLabels = List.unmodifiable(yLabels),
       cells = List.unmodifiable(cells);

  /// Reduces finite samples into UTC calendar-day rows and time-of-day columns.
  ///
  /// The operation is O(samples + buckets), does not sort or mutate the
  /// source snapshot, and bounds the matrix to 31 days × 96 buckets/day.
  factory MonitoringHeatmapData.prepare({
    required MonitoringMetric metric,
    required MonitoringTimeRange timeRange,
    int bucketsPerDay = 24,
    MonitoringHeatmapAggregation aggregation =
        MonitoringHeatmapAggregation.mean,
  }) {
    if (bucketsPerDay < 1 || bucketsPerDay > 96) {
      throw ArgumentError.value(
        bucketsPerDay,
        'bucketsPerDay',
        'Must be between 1 and 96.',
      );
    }

    final startDay = DateTime.utc(
      timeRange.start.year,
      timeRange.start.month,
      timeRange.start.day,
    );
    final endDay = DateTime.utc(
      timeRange.end.year,
      timeRange.end.month,
      timeRange.end.day,
    );
    final dayCount = endDay.difference(startDay).inDays + 1;
    if (dayCount < 1 || dayCount > 31) {
      throw ArgumentError.value(
        timeRange,
        'timeRange',
        'The heatmap supports ranges spanning at most 31 UTC days.',
      );
    }

    final bucketTotal = dayCount * bucketsPerDay;
    final sums = List<double>.filled(bucketTotal, 0);
    final mins = List<double>.filled(bucketTotal, double.infinity);
    final maxs = List<double>.filled(bucketTotal, double.negativeInfinity);
    final counts = List<int>.filled(bucketTotal, 0);
    final lastValues = List<double>.filled(bucketTotal, 0);
    final lastTimestamps = List<DateTime?>.filled(bucketTotal, null);
    final rawValues = <double>[];

    for (final sample in metric.samples) {
      if (!timeRange.contains(sample.timestamp) || !sample.value.isFinite) {
        continue;
      }
      rawValues.add(sample.value);
    }

    final isCount = aggregation == MonitoringHeatmapAggregation.count;
    final scale = isCount
        ? null
        : MonitoringChartScale.resolve(unit: metric.unit, values: rawValues);

    var sampleCount = 0;
    const dayMicros = Duration.microsecondsPerDay;
    for (final sample in metric.samples) {
      if (!timeRange.contains(sample.timestamp) || !sample.value.isFinite) {
        continue;
      }
      final timestamp = sample.timestamp.toUtc();
      final dayIndex = DateTime.utc(
        timestamp.year,
        timestamp.month,
        timestamp.day,
      ).difference(startDay).inDays;
      final elapsedMicros = timestamp
          .difference(
            DateTime.utc(timestamp.year, timestamp.month, timestamp.day),
          )
          .inMicroseconds;
      final column = (elapsedMicros * bucketsPerDay ~/ dayMicros)
          .clamp(0, bucketsPerDay - 1)
          .toInt();
      final index = dayIndex * bucketsPerDay + column;
      final value = isCount ? 1.0 : scale!.scale(sample.value);

      sums[index] += value;
      if (value < mins[index]) mins[index] = value;
      if (value > maxs[index]) maxs[index] = value;
      counts[index]++;
      final previousTimestamp = lastTimestamps[index];
      if (previousTimestamp == null || !timestamp.isBefore(previousTimestamp)) {
        lastTimestamps[index] = timestamp;
        lastValues[index] = value;
      }
      sampleCount++;
    }

    final xLabels = [
      for (var column = 0; column < bucketsPerDay; column++)
        _formatTime(column * dayMicros ~/ bucketsPerDay),
    ];
    final yLabels = [
      for (var day = 0; day < dayCount; day++)
        _formatDate(startDay.add(Duration(days: day))),
    ];
    final cells = <SimpleHeatmapCell>[];

    for (var day = 0; day < dayCount; day++) {
      for (var column = 0; column < bucketsPerDay; column++) {
        final index = day * bucketsPerDay + column;
        final count = counts[index];
        if (count == 0) continue;

        final value = switch (aggregation) {
          MonitoringHeatmapAggregation.mean => sums[index] / count,
          MonitoringHeatmapAggregation.min => mins[index],
          MonitoringHeatmapAggregation.max => maxs[index],
          MonitoringHeatmapAggregation.sum => sums[index],
          MonitoringHeatmapAggregation.count => count.toDouble(),
          MonitoringHeatmapAggregation.last => lastValues[index],
        };
        cells.add(
          SimpleHeatmapCell(
            xLabel: xLabels[column],
            yLabel: yLabels[day],
            value: value,
          ),
        );
      }
    }

    return MonitoringHeatmapData._(
      xLabels: xLabels,
      yLabels: yLabels,
      cells: cells,
      sampleCount: sampleCount,
      populatedBucketCount: cells.length,
      displayUnit: isCount ? 'samples' : scale!.displayUnit,
    );
  }

  static String _formatDate(DateTime value) =>
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static String _formatTime(int elapsedMicros) {
    final minutes = elapsedMicros ~/ Duration.microsecondsPerMinute;
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }
}

/// Static monitoring day/time heatmap backed by Tenun's existing heatmap.
///
/// The host owns collection, retention, time-range selection, and refresh.
class MonitoringTimeBucketHeatmap extends StatelessWidget {
  final MonitoringMetric metric;
  final MonitoringTimeRange timeRange;
  final int bucketsPerDay;
  final MonitoringHeatmapAggregation aggregation;
  final double height;
  final bool showLegend;
  final bool showValues;
  final bool showTooltip;

  const MonitoringTimeBucketHeatmap({
    super.key,
    required this.metric,
    required this.timeRange,
    this.bucketsPerDay = 24,
    this.aggregation = MonitoringHeatmapAggregation.mean,
    this.height = 280,
    this.showLegend = true,
    this.showValues = false,
    this.showTooltip = true,
  }) : assert(bucketsPerDay >= 1 && bucketsPerDay <= 96),
       assert(height > 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = MonitoringHeatmapData.prepare(
      metric: metric,
      timeRange: timeRange,
      bucketsPerDay: bucketsPerDay,
      aggregation: aggregation,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(metric.name, style: theme.textTheme.titleSmall),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 6),
          child: Text(
            '${data.sampleCount} samples · '
            '${data.populatedBucketCount} active buckets'
            '${data.displayUnit == null ? '' : ' · ${data.displayUnit}'}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        SizedBox(
          height: height,
          child: SimpleHeatmapChart(
            xLabels: data.xLabels,
            yLabels: data.yLabels,
            cells: data.cells,
            showLegend: showLegend,
            showValues: showValues,
            showTooltip: showTooltip,
            animationDuration: Duration.zero,
            semanticLabel:
                '${metric.name} time bucket heatmap, ${data.sampleCount} samples',
            emptyBuilder: (_) =>
                const Center(child: Text('No samples in selected time range')),
            valueFormatter: _formatValue,
          ),
        ),
      ],
    );
  }

  String _formatValue(double value) {
    if (aggregation == MonitoringHeatmapAggregation.count) {
      return value.round().toString();
    }
    final digits = value.abs() >= 100
        ? 0
        : value.abs() >= 10
        ? 1
        : 2;
    return value.toStringAsFixed(digits);
  }
}
