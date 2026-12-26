import 'package:material_ui/material_ui.dart';
import 'package:tenun_core/tenun_core.dart';

import '../heatmap/simple_heatmap_chart.dart';
import 'monitoring_chart_scale.dart';
import 'monitoring_history.dart';
import 'monitoring_time_bucket_heatmap.dart' show MonitoringHeatmapAggregation;

/// Prepared day-by-hour matrix for one immutable monitoring metric snapshot.
class MonitoringTimeHeatmapData {
  final List<String> xLabels;
  final List<String> yLabels;
  final List<SimpleHeatmapCell> cells;
  final int sampleCount;
  final String? displayUnit;
  final double? minValue;
  final double? maxValue;

  MonitoringTimeHeatmapData._({
    required List<String> xLabels,
    required List<String> yLabels,
    required List<SimpleHeatmapCell> cells,
    required this.sampleCount,
    required this.displayUnit,
    required this.minValue,
    required this.maxValue,
  }) : xLabels = List<String>.unmodifiable(xLabels),
       yLabels = List<String>.unmodifiable(yLabels),
       cells = List<SimpleHeatmapCell>.unmodifiable(cells);

  /// Groups finite observations into UTC day/hour cells.
  ///
  /// Work and memory are bounded by the source samples and [maxDays] * 24
  /// buckets. The reducer does not sort, mutate, retain, or poll the source.
  factory MonitoringTimeHeatmapData.prepare({
    required MonitoringMetric metric,
    MonitoringTimeRange? range,
    MonitoringHeatmapAggregation aggregation =
        MonitoringHeatmapAggregation.mean,
    int maxDays = 90,
  }) {
    if (maxDays < 1 || maxDays > 366) {
      throw ArgumentError.value(
        maxDays,
        'maxDays',
        'Must be between 1 and 366.',
      );
    }

    DateTime? first;
    DateTime? last;
    var selectedCount = 0;
    for (final sample in metric.samples) {
      if (!sample.value.isFinite) continue;
      if (range != null && !range.contains(sample.timestamp)) continue;
      final timestamp = sample.timestamp.toUtc();
      if (first == null || timestamp.isBefore(first)) first = timestamp;
      if (last == null || timestamp.isAfter(last)) last = timestamp;
      selectedCount++;
    }

    if (selectedCount == 0 || first == null || last == null) {
      return MonitoringTimeHeatmapData._(
        xLabels: const [],
        yLabels: const [],
        cells: const [],
        sampleCount: 0,
        displayUnit: metric.unit,
        minValue: null,
        maxValue: null,
      );
    }

    final start = range == null
        ? DateTime.utc(first.year, first.month, first.day)
        : DateTime.utc(range.start.year, range.start.month, range.start.day);
    final end = range == null
        ? DateTime.utc(last.year, last.month, last.day)
        : DateTime.utc(range.end.year, range.end.month, range.end.day);
    final dayCount = end.difference(start).inDays + 1;
    if (dayCount < 1 || dayCount > maxDays) {
      throw ArgumentError.value(
        dayCount,
        'range',
        'The heatmap range must span between 1 and $maxDays UTC days.',
      );
    }

    final buckets = List<_MonitoringHourBucket>.generate(
      dayCount * 24,
      (_) => _MonitoringHourBucket(),
      growable: false,
    );
    for (final sample in metric.samples) {
      if (!sample.value.isFinite) continue;
      if (range != null && !range.contains(sample.timestamp)) continue;
      final timestamp = sample.timestamp.toUtc();
      final day = DateTime.utc(timestamp.year, timestamp.month, timestamp.day);
      final dayIndex = day.difference(start).inDays;
      if (dayIndex < 0 || dayIndex >= dayCount) continue;
      buckets[dayIndex * 24 + timestamp.hour].add(sample.value, timestamp);
    }

    final values = <double>[];
    final rawCells = <({int day, int hour, double value, int count})>[];
    for (var day = 0; day < dayCount; day++) {
      for (var hour = 0; hour < 24; hour++) {
        final bucket = buckets[day * 24 + hour];
        if (bucket.count == 0) continue;
        final value = bucket.value(aggregation);
        values.add(value);
        rawCells.add((day: day, hour: hour, value: value, count: bucket.count));
      }
    }

    final isCount = aggregation == MonitoringHeatmapAggregation.count;
    final scale = isCount
        ? null
        : MonitoringChartScale.resolve(unit: metric.unit, values: values);
    final scaledValues = isCount
        ? values
        : values.map(scale!.scale).toList(growable: false);
    final axisRange = scale?.range;

    return MonitoringTimeHeatmapData._(
      xLabels: [
        for (var day = 0; day < dayCount; day++)
          _formatDay(start.add(Duration(days: day))),
      ],
      yLabels: [
        for (var hour = 0; hour < 24; hour++)
          '${hour.toString().padLeft(2, '0')}:00',
      ],
      cells: [
        for (var index = 0; index < rawCells.length; index++)
          SimpleHeatmapCell(
            xLabel: _formatDay(start.add(Duration(days: rawCells[index].day))),
            yLabel: '${rawCells[index].hour.toString().padLeft(2, '0')}:00',
            value: scaledValues[index],
            label: '${rawCells[index].count} samples',
          ),
      ],
      sampleCount: selectedCount,
      displayUnit: isCount ? 'samples' : scale!.displayUnit,
      minValue: axisRange?.min,
      maxValue: axisRange?.max,
    );
  }

  static String _formatDay(DateTime date) =>
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.day.toString().padLeft(2, '0')}';
}

class _MonitoringHourBucket {
  int count = 0;
  double sum = 0;
  double minimum = double.infinity;
  double maximum = double.negativeInfinity;
  double last = 0;
  DateTime? lastTimestamp;

  void add(double value, DateTime timestamp) {
    count++;
    sum += value;
    if (value < minimum) minimum = value;
    if (value > maximum) maximum = value;
    if (lastTimestamp == null || !timestamp.isBefore(lastTimestamp!)) {
      last = value;
      lastTimestamp = timestamp;
    }
  }

  double value(MonitoringHeatmapAggregation aggregation) =>
      switch (aggregation) {
        MonitoringHeatmapAggregation.mean => sum / count,
        MonitoringHeatmapAggregation.min => minimum,
        MonitoringHeatmapAggregation.max => maximum,
        MonitoringHeatmapAggregation.sum => sum,
        MonitoringHeatmapAggregation.count => count.toDouble(),
        MonitoringHeatmapAggregation.last => last,
      };
}

/// Day-by-hour monitoring heatmap backed by Tenun's existing Lite heatmap.
///
/// The default is static and ticker-free. Hosts own collection, retention,
/// refresh cadence, and any timezone conversion; this adapter groups UTC data.
class MonitoringTimeHeatmapChart extends StatelessWidget {
  final MonitoringMetric metric;
  final MonitoringTimeRange? timeRange;
  final MonitoringHeatmapAggregation aggregation;
  final int maxDays;
  final double height;
  final bool showValues;
  final bool showTooltip;
  final bool showLegend;

  const MonitoringTimeHeatmapChart({
    super.key,
    required this.metric,
    this.timeRange,
    this.aggregation = MonitoringHeatmapAggregation.mean,
    this.maxDays = 90,
    this.height = 460,
    this.showValues = false,
    this.showTooltip = true,
    this.showLegend = true,
  }) : assert(maxDays >= 1 && maxDays <= 366),
       assert(height > 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = MonitoringTimeHeatmapData.prepare(
      metric: metric,
      range: timeRange,
      aggregation: aggregation,
      maxDays: maxDays,
    );

    if (data.sampleCount == 0) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            timeRange == null
                ? 'No heatmap samples'
                : 'No samples in selected time range',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(metric.name, style: theme.textTheme.titleSmall),
        if (data.displayUnit case final unit? when unit.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              unit,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Text(
            '${data.sampleCount} samples · ${data.xLabels.length} days · '
            '${aggregation.name}',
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
            minValue: data.minValue,
            maxValue: data.maxValue,
            showValues: showValues,
            showTooltip: showTooltip,
            showLegend: showLegend,
            animationDuration: Duration.zero,
            semanticLabel:
                '${metric.name} hourly heatmap, ${data.sampleCount} samples',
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
    final abs = value.abs();
    final digits = abs >= 100
        ? 0
        : abs >= 10
        ? 1
        : 2;
    return value.toStringAsFixed(digits);
  }
}
