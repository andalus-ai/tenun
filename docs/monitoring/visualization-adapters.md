# Monitoring visualization adapters

## M2: KPI card

`MonitoringMetricCard` adapts the Core `MonitoringMetric` snapshot to a compact KPI/status presentation. It displays the metric name, formatted value, status, optional description, and optional change versus the previous value.

- Status comes from Core threshold evaluation. Missing thresholds remain `unknown`; the widget never infers health.
- Trend direction is neutral because rising/falling meaning is domain-dependent.
- The widget is static and ticker-free; hosts replace immutable snapshots.

## M3: historical time series

`MonitoringTimeSeriesChart` adapts `MonitoringMetric.samples` to the existing `SimpleLineChart` renderer. It does not add a second painter or chart engine.

- Samples are ordered chronologically before presentation.
- Animation defaults to zero duration. Hosts may opt into an entrance animation; Tenun does not poll or subscribe to metric streams.
- Warning/critical thresholds render as labelled reference lines. Min/max and a configurable moving-average overlay are optional.
- `MonitoringSeriesOverlay` accepts caller-computed, time-aligned series such as P50/P95/P99. Tenun does not estimate percentiles from sparse samples.
- Unit-aware axes use the shared `ChartScale` implementation; latency values in seconds display as milliseconds, fractional percentages as percent, and large magnitudes use SI-style prefixes.

## M4: range, bounded history, and comparison

- `MonitoringTimeRangePreset` supplies common 15m, 1h, 6h, 24h, 7d, and 30d windows. `MonitoringTimeRange` also supports explicit custom UTC start/end values.
- `MonitoringTimeRangeSelector` is controlled: the host owns the selected preset and clock, then passes the resulting range to the chart.
- `MonitoringHistoryReducer` filters samples to the selected range and applies deterministic min/max envelope downsampling. It preserves the first and last observations and local extrema to avoid averaging away spikes.
- `maxPoints` bounds rendered observations (default 240); it does not mutate or truncate the host's source snapshot.
- `MonitoringHistoryReducer.prepare` creates a reusable immutable `MonitoringHistorySnapshot` tied to the exact metric object, range, and point budget. Hosts can retain and pass it through unrelated widget rebuilds; a new metric snapshot requires new prepared history.
- Previous-period comparison maps current sample positions to the equivalent elapsed-time positions in the immediately preceding window and linearly interpolates between previous observations. It is shown only when a range and previous-period samples are supplied.
- Existing caller-supplied overlays retain their original sample-index alignment through filtering and downsampling.

## M5: value distribution histogram

`MonitoringDistributionChart` adapts the metric's immutable sample snapshot to the existing lightweight `SimpleBarChart` renderer. It bins finite observations in linear time without sorting or retaining a second copy of the host snapshot.

- The default is 20 bins, bounded to 1–100; the chart uses `Duration.zero` so it stays on the ticker-free static path.
- The selected `MonitoringTimeRange` is applied inclusively before binning.
- Values are normalized through the shared `ChartScale` adapter, so seconds display as milliseconds and fractional percentages display as percentages.
- Constant-valued datasets receive a small padded domain; the maximum observation is included in the final bucket.
- The host still owns collection, aggregation policy, retention, and refresh cadence. Tenun does not estimate a distribution from downsampled line-chart points.

## M6: time-bucket heatmap

`MonitoringTimeHeatmapChart` groups finite metric observations into a UTC day-by-hour matrix and delegates rendering to the existing Lite `SimpleHeatmapChart`.

- Supports average (default), minimum, maximum, and last-chronological-value aggregation per hour.
- Applies the optional `MonitoringTimeRange` inclusively and uses the same shared monitoring unit scale as the time-series adapter.
- Limits the rendered window to 90 days by default (configurable up to 366) to bound the matrix to at most 8,784 cells.
- Missing hours remain empty cells; non-finite samples are ignored. `last` means latest timestamp, not last item in input order.
- Rendering is static (`Duration.zero`). The host owns collection, retention, refresh cadence, and any conversion from its preferred timezone to UTC.

## Ownership boundary

The host application owns collection, polling, streaming, retention, alert delivery, aggregation, server-side percentile computation, and refresh cadence. Tenun performs deterministic presentation preparation on immutable snapshots. Static rendering remains the default; no background task, timer, stream subscription, or cache is created by these adapters.


## Controlled point interaction (M5)

`MonitoringTimeSeriesChart` exposes `activePointIndex` and
`onActivePointChanged` for host-controlled crosshair/point selection. The index
is relative to the prepared (filtered/downsampled) history shown by the chart;
the callback returns a `MonitoringHistoryPoint`, including its original
`sourceIndex`, so hosts can map a selected or hovered point back to their
unfiltered metric snapshot.

When `onActivePointChanged` is supplied, the host owns the active selection and
feeds the updated `activePointIndex` back into the widget. Without the callback,
`SimpleLineChart` retains its existing local interaction behavior. Hovering
updates the selection and leaving the chart clears it. Point taps continue to
use the existing `onPointTap` API. This adds no polling, timers, streams, or
additional renderer; setting `showTooltip: false` still permits a host to
observe selection without rendering a tooltip.


## M7: append-oriented live history

Tenun consumes MonitoringMetricWindowSnapshot through the existing
MonitoringTimeSeriesChart adapter; it does not own ingestion or a stream
subscription.

```dart
final window = MonitoringMetricWindow(capacity: 240);
window.appendAll(incomingSamples);

// Reuse this object until the next successful window mutation.
final snapshot = window.snapshot;
final metricSnapshot = snapshot.toMetric(baseMetric: metricMetadata);

MonitoringTimeSeriesChart(metric: metricSnapshot);
```

- snapshot.revision changes once per successful append, batch, replacement,
  or clear operation. Hosts should coalesce incoming feed events and publish a
  new metric/chart snapshot only when that revision changes.
- Repeated window.snapshot reads within one revision return the same
  immutable object; its sample list and extrema are stable.
- toMetric preserves the base metric's identity, value, unit, description,
  previous value, update time, and thresholds while replacing its sample list.
- The chart still runs the existing bounded history reducer and Lite
  SimpleLineChart. Snapshot reuse avoids repeated source-list materialization
  between updates; it does not imply incremental chart preparation or
  zero-copy rendering.
- Historical corrections use replaceSamples; publish the resulting new
  revision and rebuild prepared history. Static rendering remains the default.
## M6: time-bucket heatmap

`MonitoringTimeBucketHeatmap` maps finite metric observations into UTC calendar-day rows and time-of-day columns, using the existing `SimpleHeatmapChart` renderer.

- The host supplies an explicit `MonitoringTimeRange`; no wall clock, polling, or implicit rolling window is introduced.
- The default is 24 hourly buckets per day. Resolution is configurable from 1 to 96 buckets/day and the matrix is bounded to 31 UTC days.
- Aggregation is explicit: mean (default), min, max, sum, count, or chronologically last observation. Count reports samples and does not apply the metric's unit transform.
- Other aggregations reuse `MonitoringChartScale`, preserving seconds-to-milliseconds and fractional-percent display.
- Empty buckets are omitted so the renderer presents gaps rather than invented zero values. Non-finite samples are ignored.
- Rendering uses `SimpleHeatmapChart` with zero animation duration. Hosts own collection, retention, timezone presentation policy, and refresh cadence.
