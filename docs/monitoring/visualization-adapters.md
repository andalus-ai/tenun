# Monitoring visualization adapters (M2)

## KPI card

`MonitoringMetricCard` adapts the Core `MonitoringMetric` snapshot to a
compact KPI/status presentation. It displays the metric name, formatted value,
status, optional description, and optional change versus the previous value.

## Semantics

- Status is read from Core threshold evaluation. Missing thresholds remain
  `unknown`; the widget never infers health.
- Trend direction is neutral. Rising is not inherently good or bad (for
  example, rising revenue may be good while rising latency may be bad).
- Currency prefix support is deliberately simple: a unit beginning with
  `$` is placed before the numeric value; other units are suffixes.
- The widget is static and ticker-free. It has no timers, streams, controllers,
  or data collection responsibilities.
- Hosts replace the immutable metric snapshot when data changes.

## Scope boundary

M2 adds the first monitoring presentation adapter and public entrypoint.
Existing chart families remain authoritative for sparklines, gauges, and
progress charts. Those adapters will be added in follow-up slices after their
existing renderer contracts and Lite/static lifecycle are verified.
