import 'package:flutter/material.dart';
import 'package:tenun_core/core/chart_api_options.dart';
import 'package:tenun_core/core/monitoring_metric.dart';

/// Lightweight KPI card for a [MonitoringMetric] snapshot.
///
/// This widget deliberately has no animation controller, timer, stream, or
/// polling behavior. Rebuild it only when the host supplies a new immutable
/// metric snapshot. Trend direction is informational; it is not colored as
/// good or bad because whether a rising value is desirable is domain-specific.
class MonitoringMetricCard extends StatelessWidget {
  final MonitoringMetric metric;
  final int precision;
  final bool showDescription;
  final bool compact;
  final EdgeInsetsGeometry padding;

  const MonitoringMetricCard({
    super.key,
    required this.metric,
    this.precision = 1,
    this.showDescription = true,
    this.compact = false,
    this.padding = const EdgeInsets.all(16),
  }) : assert(precision >= 0 && precision <= 12);

  String get _formattedValue {
    final value = metric.value.toStringAsFixed(precision);
    final unit = metric.unit;
    if (unit == null || unit.isEmpty) return value;
    if (unit.startsWith(r'$')) return '$unit$value';
    return '$value $unit';
  }

  String _statusLabel(MonitoringStatus status) => switch (status) {
    MonitoringStatus.healthy => 'Healthy',
    MonitoringStatus.warning => 'Warning',
    MonitoringStatus.critical => 'Critical',
    MonitoringStatus.unknown => 'Unknown',
  };

  Color _statusColor(ColorScheme scheme, MonitoringStatus status) =>
      switch (status) {
        MonitoringStatus.healthy => Colors.green,
        MonitoringStatus.warning => Colors.orange,
        MonitoringStatus.critical => scheme.error,
        MonitoringStatus.unknown => scheme.outline,
      };

  IconData _trendIcon(MonitoringTrend trend) => switch (trend) {
    MonitoringTrend.rising => Icons.trending_up,
    MonitoringTrend.falling => Icons.trending_down,
    MonitoringTrend.stable => Icons.trending_flat,
    MonitoringTrend.unknown => Icons.remove,
  };

  String _trendLabel() {
    final change = metric.changePercent;
    if (change == null) return 'No previous value';
    final direction = switch (metric.trend) {
      MonitoringTrend.rising => 'Increasing',
      MonitoringTrend.falling => 'Decreasing',
      MonitoringTrend.stable => 'Unchanged',
      MonitoringTrend.unknown => 'Trend unavailable',
    };
    if (metric.trend == MonitoringTrend.stable) return direction;
    return '$direction ${change.abs().toStringAsFixed(1)}% vs previous';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _statusColor(theme.colorScheme, metric.status);
    final statusLabel = _statusLabel(metric.status);
    final semanticsLabel = [
      '${metric.name}, $_formattedValue, status $statusLabel.',
      _trendLabel(),
    ].join(' ');

    return ChartAccessibilityOptions(
      semanticLabel: semanticsLabel,
    ).wrap(
      Container(
        padding: padding,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    metric.name,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _formattedValue,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (compact
                          ? theme.textTheme.headlineSmall
                          : theme.textTheme.headlineMedium)
                      ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (!compact && showDescription && metric.description != null) ...[
              const SizedBox(height: 4),
              Text(
                metric.description!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (metric.previousValue != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    _trendIcon(metric.trend),
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      _trendLabel(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      image: false,
      container: true,
    );
  }
}
