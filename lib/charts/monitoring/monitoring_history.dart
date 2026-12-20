import 'package:flutter/material.dart';
import 'package:tenun_core/core/monitoring_metric.dart';

/// Common monitoring dashboard windows. Custom windows use
/// [MonitoringTimeRange].
enum MonitoringTimeRangePreset {
  last15Minutes,
  lastHour,
  last6Hours,
  last24Hours,
  last7Days,
  last30Days,
}

extension MonitoringTimeRangePresetPresentation on MonitoringTimeRangePreset {
  String get label => switch (this) {
    MonitoringTimeRangePreset.last15Minutes => '15m',
    MonitoringTimeRangePreset.lastHour => '1h',
    MonitoringTimeRangePreset.last6Hours => '6h',
    MonitoringTimeRangePreset.last24Hours => '24h',
    MonitoringTimeRangePreset.last7Days => '7d',
    MonitoringTimeRangePreset.last30Days => '30d',
  };

  Duration get duration => switch (this) {
    MonitoringTimeRangePreset.last15Minutes => const Duration(minutes: 15),
    MonitoringTimeRangePreset.lastHour => const Duration(hours: 1),
    MonitoringTimeRangePreset.last6Hours => const Duration(hours: 6),
    MonitoringTimeRangePreset.last24Hours => const Duration(hours: 24),
    MonitoringTimeRangePreset.last7Days => const Duration(days: 7),
    MonitoringTimeRangePreset.last30Days => const Duration(days: 30),
  };
}

/// An explicit, immutable UTC time window. Use [fromPreset] for common ranges.
class MonitoringTimeRange {
  final DateTime start;
  final DateTime end;

  MonitoringTimeRange({required DateTime start, required DateTime end})
    : start = start.toUtc(),
      end = end.toUtc() {
    if (!this.end.isAfter(this.start)) {
      throw ArgumentError('Monitoring time range end must be after start.');
    }
  }

  factory MonitoringTimeRange.fromPreset(
    MonitoringTimeRangePreset preset, {
    required DateTime end,
  }) {
    final utcEnd = end.toUtc();
    return MonitoringTimeRange(
      start: utcEnd.subtract(preset.duration),
      end: utcEnd,
    );
  }

  Duration get duration => end.difference(start);

  MonitoringTimeRange get previousPeriod =>
      MonitoringTimeRange(start: start.subtract(duration), end: start);

  bool contains(DateTime timestamp) {
    final value = timestamp.toUtc();
    return !value.isBefore(start) && !value.isAfter(end);
  }
}

/// A sample and its original index, retained so caller-supplied overlays stay
/// aligned after filtering and downsampling.
class MonitoringHistoryPoint {
  final int sourceIndex;
  final MetricSample sample;

  const MonitoringHistoryPoint({
    required this.sourceIndex,
    required this.sample,
  });
}

/// Prepared immutable history tied to one exact metric snapshot and view range.
///
/// Hosts may retain this object while the metric snapshot, range, and point
/// budget remain unchanged, avoiding repeated reduction during unrelated UI
/// rebuilds. It never owns or updates the source metric.
class MonitoringHistorySnapshot {
  final MonitoringMetric metric;
  final MonitoringTimeRange? range;
  final int maxPoints;
  final List<MonitoringHistoryPoint> points;

  MonitoringHistorySnapshot._({
    required this.metric,
    required this.range,
    required this.maxPoints,
    required List<MonitoringHistoryPoint> points,
  }) : points = List<MonitoringHistoryPoint>.unmodifiable(points);

  bool matches({
    required MonitoringMetric metric,
    required MonitoringTimeRange? range,
    required int maxPoints,
  }) {
    final sameRange = this.range == null
        ? range == null
        : range != null &&
              this.range!.start == range.start &&
              this.range!.end == range.end;
    return identical(this.metric, metric) &&
        sameRange &&
        this.maxPoints == maxPoints;
  }
}

/// Deterministic, bounded preparation of immutable metric history snapshots.
class MonitoringHistoryReducer {
  const MonitoringHistoryReducer._();

  static MonitoringHistorySnapshot prepare({
    required MonitoringMetric metric,
    MonitoringTimeRange? range,
    int maxPoints = 240,
  }) {
    return MonitoringHistorySnapshot._(
      metric: metric,
      range: range,
      maxPoints: maxPoints,
      points: selectAndDownsample(
        samples: metric.samples,
        range: range,
        maxPoints: maxPoints,
      ),
    );
  }

  static List<MonitoringHistoryPoint> selectAndDownsample({
    required List<MetricSample> samples,
    MonitoringTimeRange? range,
    int maxPoints = 240,
  }) {
    if (maxPoints < 3) {
      throw ArgumentError.value(maxPoints, 'maxPoints', 'Must be at least 3.');
    }

    final selected = <MonitoringHistoryPoint>[
      for (var index = 0; index < samples.length; index++)
        if (range == null || range.contains(samples[index].timestamp))
          MonitoringHistoryPoint(sourceIndex: index, sample: samples[index]),
    ];

    // Most host snapshots are already chronological. Keep that common path
    // linear and pay the sort cost only for out-of-order input.
    var chronological = true;
    for (var index = 1; index < selected.length; index++) {
      if (selected[index].sample.timestamp.isBefore(
        selected[index - 1].sample.timestamp,
      )) {
        chronological = false;
        break;
      }
    }
    if (!chronological) {
      selected.sort((a, b) {
        final byTime = a.sample.timestamp.compareTo(b.sample.timestamp);
        return byTime != 0 ? byTime : a.sourceIndex.compareTo(b.sourceIndex);
      });
    }

    return List<MonitoringHistoryPoint>.unmodifiable(
      _downsample(selected, maxPoints: maxPoints),
    );
  }

  /// Min/max envelope reduction. It retains the first/last observations and
  /// local extrema, rather than averaging away short-lived spikes.
  static List<MonitoringHistoryPoint> _downsample(
    List<MonitoringHistoryPoint> points, {
    int maxPoints = 240,
  }) {
    if (maxPoints < 3) {
      throw ArgumentError.value(maxPoints, 'maxPoints', 'Must be at least 3.');
    }
    if (points.length <= maxPoints) return List.unmodifiable(points);
    if (maxPoints == 3) {
      var extremeIndex = 1;
      var extremeDeviation = -1.0;
      final first = points.first.sample.value;
      final last = points.last.sample.value;
      for (var index = 1; index < points.length - 1; index++) {
        final fraction = index / (points.length - 1);
        final baseline = first + (last - first) * fraction;
        final deviation = (points[index].sample.value - baseline).abs();
        if (deviation > extremeDeviation) {
          extremeDeviation = deviation;
          extremeIndex = index;
        }
      }
      return [points.first, points[extremeIndex], points.last];
    }

    final bucketCount = (maxPoints - 2) ~/ 2;
    final bucketSize = (points.length - 2) / bucketCount;
    final result = <MonitoringHistoryPoint>[points.first];

    for (var bucket = 0; bucket < bucketCount; bucket++) {
      final start = 1 + (bucket * bucketSize).floor();
      final end = (1 + ((bucket + 1) * bucketSize).floor()).clamp(
        start + 1,
        points.length - 1,
      );
      var minIndex = start;
      var maxIndex = start;
      for (var index = start + 1; index < end; index++) {
        if (points[index].sample.value < points[minIndex].sample.value) {
          minIndex = index;
        }
        if (points[index].sample.value > points[maxIndex].sample.value) {
          maxIndex = index;
        }
      }
      if (minIndex <= maxIndex) {
        result.add(points[minIndex]);
        if (maxIndex != minIndex) result.add(points[maxIndex]);
      } else {
        result.add(points[maxIndex]);
        if (maxIndex != minIndex) result.add(points[minIndex]);
      }
    }

    result.add(points.last);
    if (result.length <= maxPoints) return result;
    return [...result.take(maxPoints - 1), points.last];
  }
}

/// Aligns a previous-period series to current sample positions by elapsed-time
/// fraction. Values are linearly interpolated between surrounding observations.
class MonitoringHistoryComparison {
  const MonitoringHistoryComparison._();

  static List<double> align({
    required List<MetricSample> currentSamples,
    required List<MetricSample> previousSamples,
    required MonitoringTimeRange currentRange,
  }) {
    if (previousSamples.isEmpty || currentSamples.isEmpty) return const [];

    final previousRange = currentRange.previousPeriod;
    final previous = [...previousSamples]
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final durationMicros = currentRange.duration.inMicroseconds;

    return List<double>.unmodifiable([
      for (final current in currentSamples)
        _interpolate(
          previous,
          previousRange.start.add(
            Duration(
              microseconds:
                  (((current.timestamp
                                      .difference(currentRange.start)
                                      .inMicroseconds /
                                  durationMicros)
                              .clamp(0.0, 1.0)) *
                          previousRange.duration.inMicroseconds)
                      .round(),
            ),
          ),
        ),
    ]);
  }

  static double _interpolate(List<MetricSample> samples, DateTime target) {
    if (!target.isAfter(samples.first.timestamp)) return samples.first.value;
    if (!target.isBefore(samples.last.timestamp)) return samples.last.value;

    for (var index = 1; index < samples.length; index++) {
      final right = samples[index];
      if (right.timestamp.isBefore(target)) continue;
      final left = samples[index - 1];
      final span = right.timestamp.difference(left.timestamp).inMicroseconds;
      if (span <= 0) return right.value;
      final elapsed = target.difference(left.timestamp).inMicroseconds;
      final fraction = elapsed / span;
      return left.value + (right.value - left.value) * fraction;
    }
    return samples.last.value;
  }
}

/// Controlled preset selector. The host owns the selected range and its clock.
class MonitoringTimeRangeSelector extends StatelessWidget {
  final MonitoringTimeRangePreset selected;
  final ValueChanged<MonitoringTimeRangePreset> onChanged;
  final List<MonitoringTimeRangePreset> presets;

  const MonitoringTimeRangeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.presets = MonitoringTimeRangePreset.values,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final preset in presets)
          ChoiceChip(
            label: Text(preset.label),
            selected: preset == selected,
            onSelected: preset == selected ? null : (_) => onChanged(preset),
          ),
      ],
    );
  }
}
