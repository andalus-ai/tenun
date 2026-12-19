# Monitoring visualization adapters

## M2: KPI card

MonitoringMetricCard adapts the Core MonitoringMetric snapshot to a compact KPI/status presentation. It displays the metric name, formatted value, status, optional description, and optional change versus the previous value.

- Status comes from Core threshold evaluation. Missing thresholds remain unknown; the widget never infers health.
- Trend direction is neutral because rising/falling meaning is domain-dependent.
- The widget is static and ticker-free; hosts replace immutable snapshots.

## M3: historical time series

MonitoringTimeSeriesChart adapts MonitoringMetric.samples to the existing SimpleLineChart renderer. It does not add a second painter or chart engine.

- Samples are sorted by timestamp before presentation.
- Animation defaults to zero duration. Hosts may opt into an entrance animation; Tenun does not poll or subscribe to metric streams.
- Warning/critical thresholds render as labelled reference lines. Min/max and a configurable moving-average overlay are optional.
- MonitoringSeriesOverlay accepts caller-computed, time-aligned series such as P50/P95/P99. Tenun does not estimate percentiles from a potentially sparse sample window.
- Axis bounds are data-driven and do not force zero into latency ranges. Seconds display as milliseconds; fractional percentages convert to percent; large magnitudes use k/M/B display units.
- Every overlay must provide exactly one finite value per metric sample.

## Ownership boundary

The host application owns collection, polling, streaming, retention, alert delivery, aggregation, and server-side percentile computation. Tenun renders immutable snapshots and supplied overlays. Static rendering remains the default.
