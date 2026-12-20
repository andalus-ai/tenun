import 'package:flutter/material.dart';
import 'package:tenun_core/core/monitoring_metric.dart';

import '../bar/simple_bar_chart.dart';
import 'monitoring_chart_scale.dart';
import 'monitoring_history.dart';

/// One bucket in a prepared monitoring value distribution.
class MonitoringDistributionBin {
  final double lowerBound;
  final double upperBound;
  final int count;

  const MonitoringDistributionBin({
    required this.lowerBound,
    required this.upperBound,
    required this.count,
  });

  String get label => '${_formatBound(lowerBound)}–${_formatBound(upperBound)}';

  static String _formatBound(double value) {
    final abs = value.abs();
    final digits = abs >= 100
        ? 0
        : abs >= 10
        ? 1
        : 2;
    return value.toStringAsFixed(digits);
  }
}

/// Immutable, bounded histogram data derived from a MonitoringMetric snapshot.
class MonitoringDistributionData {
  final List<MonitoringDistributionBin> bins;
  final int sampleCount;
  final double min;
  final double max;
  final String? displayUnit;

  MonitoringDistributionData._({
    required List<MonitoringDistributionBin> bins,
    required this.sampleCount,
    required this.min,
    required this.max,
    required this.displayUnit,
  }) : bins = List<MonitoringDistributionBin>.unmodifiable(bins);

  /// Builds a histogram in O(samples + bins) time without sorting or copying
  /// the host's metric snapshot. Non-finite observations are ignored.
  factory MonitoringDistributionData.prepare({
    required MonitoringMetric metric,
    MonitoringTimeRange? range,
    int binCount = 20,
  }) {
    if (binCount < 1 || binCount > 100) {
      throw ArgumentError.value(
        binCount,
        'binCount',
        'Must be between 1 and 100.',
      );
    }

    final selected = <double>[];
    for (final sample in metric.samples) {
      if (range != null && !range.contains(sample.timestamp)) continue;
      if (sample.value.isFinite) selected.add(sample.value);
    }

    if (selected.isEmpty) {
      return MonitoringDistributionData._(
        bins: const [],
        sampleCount: 0,
        min: 0,
        max: 0,
        displayUnit: metric.unit,
      );
    }

    final scale = MonitoringChartScale.resolve(
      unit: metric.unit,
      values: selected,
    );
    var lower = double.infinity;
    var upper = double.negativeInfinity;
    for (final value in selected) {
      final scaled = scale.scale(value);
      if (scaled < lower) lower = scaled;
      if (scaled > upper) upper = scaled;
    }

    if (lower == upper) {
      final padding = lower == 0 ? 0.5 : lower.abs() * 0.05;
      lower -= padding;
      upper += padding;
    }

    final width = (upper - lower) / binCount;
    final counts = List<int>.filled(binCount, 0);
    for (final value in selected) {
      final scaled = scale.scale(value);
      final index = ((scaled - lower) / width)
          .floor()
          .clamp(0, binCount - 1)
          .toInt();
      counts[index]++;
    }

    return MonitoringDistributionData._(
      bins: [
        for (var index = 0; index < binCount; index++)
          MonitoringDistributionBin(
            lowerBound: lower + index * width,
            upperBound: lower + (index + 1) * width,
            count: counts[index],
          ),
      ],
      sampleCount: selected.length,
      min: lower,
      max: upper,
      displayUnit: scale.displayUnit,
    );
  }
}

/// Static monitoring histogram backed by Tenun's lightweight bar renderer.
///
/// The host owns sample collection, retention, and refresh cadence. This
/// adapter only bins the immutable samples supplied by [metric].
class MonitoringDistributionChart extends StatelessWidget {
  final MonitoringMetric metric;
  final MonitoringTimeRange? timeRange;
  final int binCount;
  final double height;
  final bool showValues;
  final bool showSummary;
  final bool showTooltip;

  const MonitoringDistributionChart({
    super.key,
    required this.metric,
    this.timeRange,
    this.binCount = 20,
    this.height = 220,
    this.showValues = false,
    this.showSummary = true,
    this.showTooltip = true,
  }) : assert(binCount >= 1 && binCount <= 100),
       assert(height > 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distribution = MonitoringDistributionData.prepare(
      metric: metric,
      range: timeRange,
      binCount: binCount,
    );

    if (distribution.sampleCount == 0) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            timeRange == null
                ? 'No distribution samples'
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
        if (distribution.displayUnit case final unit? when unit.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              unit,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (showSummary)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 2),
            child: Text(
              '${distribution.sampleCount} samples · '
              'min ${_formatSummary(distribution.min)} · '
              'max ${_formatSummary(distribution.max)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        SizedBox(
          height: height,
          child: SimpleBarChart(
            data: [
              for (final bin in distribution.bins)
                SimpleBarChartData(
                  label: bin.label,
                  value: bin.count.toDouble(),
                ),
            ],
            showValues: showValues,
            showTooltip: showTooltip,
            showGrid: true,
            animationDuration: Duration.zero,
            semanticLabel:
                '${metric.name} distribution, ${distribution.sampleCount} samples',
          ),
        ),
      ],
    );
  }

  static String _formatSummary(double value) {
    final abs = value.abs();
    final digits = abs >= 100
        ? 0
        : abs >= 10
        ? 1
        : 2;
    return value.toStringAsFixed(digits);
  }
}
