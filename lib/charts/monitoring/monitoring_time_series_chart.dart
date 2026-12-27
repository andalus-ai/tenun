import 'package:material_ui/material_ui.dart';
import 'package:tenun_core/tenun_core.dart';

import '../common/simple_chart_reference_line.dart';
import '../line/simple_line_chart.dart';
import 'monitoring_chart_scale.dart';
import 'monitoring_history.dart';

/// A caller-supplied, time-aligned series such as server-computed P50/P95/P99.
/// Null entries represent unavailable percentile windows and remain aligned
/// with the original metric sample positions.
class MonitoringSeriesOverlay {
  final String name;
  final List<double?> values;
  final Color? color;
  final SimpleTrendLineStyle lineStyle;

  MonitoringSeriesOverlay({
    required this.name,
    required List<double?> values,
    this.color,
    this.lineStyle = SimpleTrendLineStyle.dashed,
  }) : values = List<double?>.unmodifiable(values) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'Must not be empty.');
    }
    if (this.values.any((value) => value != null && !value.isFinite)) {
      throw ArgumentError.value(values, 'values', 'Values must be finite.');
    }
  }
}

/// Historical monitoring chart backed by Tenun's existing Lite line renderer.
///
/// Hosts own collection, polling, streaming, retention, and snapshot updates.
/// Tenun filters and reduces the supplied immutable history for presentation.
class MonitoringTimeSeriesChart extends StatelessWidget {
  final MonitoringMetric metric;
  final List<MonitoringSeriesOverlay> overlays;
  final MonitoringTimeRange? timeRange;
  final int maxPoints;
  final MonitoringHistorySnapshot? historySnapshot;
  final List<MetricSample> previousPeriodSamples;
  final bool showPreviousPeriod;
  final bool showArea;
  final bool showThresholds;
  final bool showMinMax;
  final bool showMovingAverage;
  final int movingAverageWindow;
  final bool showLegend;
  final bool showTooltip;
  final double height;
  final Duration animationDuration;

  /// Active index in the prepared (filtered/downsampled) history.
  final int? activePointIndex;

  /// Reports the corresponding original history point, not a reduced index.
  final ValueChanged<MonitoringHistoryPoint?>? onActivePointChanged;

  const MonitoringTimeSeriesChart({
    super.key,
    required this.metric,
    this.overlays = const [],
    this.timeRange,
    this.maxPoints = 240,
    this.historySnapshot,
    this.previousPeriodSamples = const [],
    this.showPreviousPeriod = false,
    this.showArea = false,
    this.showThresholds = true,
    this.showMinMax = false,
    this.showMovingAverage = false,
    this.movingAverageWindow = 5,
    this.showLegend = true,
    this.showTooltip = true,
    this.height = 240,
    this.animationDuration = Duration.zero,
    this.activePointIndex,
    this.onActivePointChanged,
  }) : assert(maxPoints >= 3),
       assert(movingAverageWindow >= 2),
       assert(height > 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preparedHistory = historySnapshot;
    if (preparedHistory != null &&
        !preparedHistory.matches(
          metric: metric,
          range: timeRange,
          maxPoints: maxPoints,
        )) {
      throw ArgumentError(
        'historySnapshot must match the exact metric snapshot, range, '
        'and maxPoints.',
      );
    }
    final history =
        preparedHistory?.points ??
        MonitoringHistoryReducer.prepare(
          metric: metric,
          range: timeRange,
          maxPoints: maxPoints,
        ).points;
    final samples = history
        .map((point) => point.sample)
        .toList(growable: false);

    if (samples.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            timeRange == null
                ? 'No historical samples'
                : 'No samples in selected time range',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    for (final overlay in overlays) {
      if (overlay.values.length != metric.samples.length) {
        throw ArgumentError(
          'Overlay "${overlay.name}" must contain one value per '
          'original metric sample.',
        );
      }
    }

    final comparisonValues = showPreviousPeriod && timeRange != null
        ? MonitoringHistoryComparison.align(
            currentSamples: samples,
            previousSamples: previousPeriodSamples
                .where(
                  (sample) =>
                      timeRange!.previousPeriod.contains(sample.timestamp),
                )
                .toList(growable: false),
            currentRange: timeRange!,
          )
        : const <double>[];

    final rawValues = <double>[
      ...samples.map((sample) => sample.value),
      ...overlays.expand(
        (overlay) => history
            .map((point) => overlay.values[point.sourceIndex])
            .whereType<double>(),
      ),
      ...comparisonValues,
      ..._thresholdValues(showThresholds ? metric.thresholds : null),
    ];
    final scale = MonitoringChartScale.resolve(
      unit: metric.unit,
      values: rawValues,
    );
    final range = scale.range;
    final labels = samples.map(_formatTimestamp).toList(growable: false);

    final chartSeries = <SimpleTrendSeries>[
      SimpleTrendSeries(
        name: metric.name,
        points: [
          for (var index = 0; index < samples.length; index++)
            SimpleTrendPoint(
              label: labels[index],
              value: scale.scale(samples[index].value),
            ),
        ],
        color: theme.colorScheme.primary,
        strokeWidth: 2.6,
      ),
      for (final overlay in overlays)
        SimpleTrendSeries(
          name: overlay.name,
          points: [
            for (var index = 0; index < history.length; index++)
              SimpleTrendPoint(
                label: labels[index],
                value: overlay.values[history[index].sourceIndex] == null
                    ? null
                    : scale.scale(overlay.values[history[index].sourceIndex]!),
              ),
          ],
          color: overlay.color,
          lineStyle: overlay.lineStyle,
        ),
      if (comparisonValues.length == samples.length)
        SimpleTrendSeries(
          name: 'Previous period',
          points: [
            for (var index = 0; index < samples.length; index++)
              SimpleTrendPoint(
                label: labels[index],
                value: scale.scale(comparisonValues[index]),
              ),
          ],
          color: theme.colorScheme.tertiary,
          lineStyle: SimpleTrendLineStyle.dashed,
        ),
      if (showMovingAverage)
        SimpleTrendSeries(
          name: 'Moving average ($movingAverageWindow)',
          points: _movingAverage(
            samples,
            labels,
            scale,
            window: movingAverageWindow,
          ),
          color: theme.colorScheme.secondary,
          lineStyle: SimpleTrendLineStyle.dotted,
        ),
    ];

    final referenceLines = <SimpleChartReferenceLine>[];
    if (showThresholds && metric.thresholds != null) {
      final thresholds = metric.thresholds!;
      _addThreshold(
        referenceLines,
        thresholds.warningLow,
        'Warning low',
        Colors.orange,
        scale,
      );
      _addThreshold(
        referenceLines,
        thresholds.warningHigh,
        'Warning high',
        Colors.orange,
        scale,
      );
      _addThreshold(
        referenceLines,
        thresholds.criticalLow,
        'Critical low',
        theme.colorScheme.error,
        scale,
      );
      _addThreshold(
        referenceLines,
        thresholds.criticalHigh,
        'Critical high',
        theme.colorScheme.error,
        scale,
      );
    }

    if (showMinMax) {
      final values = samples.map((sample) => sample.value);
      final minValue = values.reduce((a, b) => a < b ? a : b);
      final maxValue = values.reduce((a, b) => a > b ? a : b);
      referenceLines.add(
        SimpleChartReferenceLine(
          value: scale.scale(minValue),
          label: 'Min',
          color: theme.colorScheme.outline,
          lineStyle: SimpleChartReferenceLineStyle.dotted,
        ),
      );
      if (maxValue != minValue) {
        referenceLines.add(
          SimpleChartReferenceLine(
            value: scale.scale(maxValue),
            label: 'Max',
            color: theme.colorScheme.outline,
            lineStyle: SimpleChartReferenceLineStyle.dotted,
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(metric.name, style: theme.textTheme.titleSmall),
        ),
        if (scale.displayUnit != null && scale.displayUnit!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              scale.displayUnit!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        SizedBox(
          height: height,
          child: SimpleLineChart(
            series: chartSeries,
            minValue: range.min,
            maxValue: range.max,
            includeZero: false,
            showArea: showArea,
            showLegend: showLegend,
            showTooltip: showTooltip,
            showDots: samples.length <= 24,
            showValues: false,
            referenceLines: referenceLines,
            animationDuration: animationDuration,
            activePointIndex: activePointIndex,
            onActivePointIndexChanged: onActivePointChanged == null
                ? null
                : (index) => onActivePointChanged!(
                    index == null || index < 0 || index >= history.length
                        ? null
                        : history[index],
                  ),
            valueFormatter: _formatScaled,
            semanticLabel: '${metric.name} historical time series',
          ),
        ),
      ],
    );
  }

  static List<double> _thresholdValues(MetricThresholds? thresholds) {
    if (thresholds == null) return const [];
    return [
      if (thresholds.warningLow case final value?) value,
      if (thresholds.warningHigh case final value?) value,
      if (thresholds.criticalLow case final value?) value,
      if (thresholds.criticalHigh case final value?) value,
    ];
  }

  static String _formatScaled(double value) {
    final abs = value.abs();
    final precision = abs == 0 || abs >= 100
        ? 0
        : abs >= 10
        ? 1
        : abs >= 1
        ? 2
        : 3;
    var result = value.toStringAsFixed(precision);
    if (result.contains('.')) {
      result = result.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return result;
  }

  static void _addThreshold(
    List<SimpleChartReferenceLine> lines,
    double? value,
    String label,
    Color color,
    MonitoringChartScale scale,
  ) {
    if (value == null) return;
    lines.add(
      SimpleChartReferenceLine(
        value: scale.scale(value),
        label: label,
        color: color,
        lineStyle: SimpleChartReferenceLineStyle.dashed,
      ),
    );
  }

  static List<SimpleTrendPoint> _movingAverage(
    List<MetricSample> samples,
    List<String> labels,
    MonitoringChartScale scale, {
    required int window,
  }) {
    final result = <SimpleTrendPoint>[];
    var sum = 0.0;
    for (var index = 0; index < samples.length; index++) {
      sum += samples[index].value;
      if (index >= window) sum -= samples[index - window].value;
      final count = index + 1 < window ? index + 1 : window;
      result.add(
        SimpleTrendPoint(label: labels[index], value: scale.scale(sum / count)),
      );
    }
    return result;
  }

  static String _formatTimestamp(MetricSample sample) {
    final time = sample.timestamp.toLocal();
    return '${time.month}/${time.day} '
        '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }
}
