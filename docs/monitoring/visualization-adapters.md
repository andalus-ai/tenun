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

## Ownership boundary

The host application owns collection, polling, streaming, retention, alert delivery, aggregation, server-side percentile computation, and refresh cadence. Tenun performs deterministic presentation preparation on immutable snapshots. Static rendering remains the default; no background task, timer, stream subscription, or cache is created by these adapters.


## M6: time-bucket heatmap

`MonitoringTimeBucketHeatmap` maps finite metric observations into UTC calendar-day rows and time-of-day columns, using the existing `SimpleHeatmapChart` renderer.

- The host supplies an explicit `MonitoringTimeRange`; no wall clock, polling, or implicit rolling window is introduced.
- The default is 24 hourly buckets per day. Resolution is configurable from 1 to 96 buckets/day and the matrix is bounded to 31 UTC days.
- Aggregation is explicit: mean (default), min, max, sum, count, or chronologically last observation. Count reports samples and does not apply the metric's unit transform.
- Other aggregations reuse `MonitoringChartScale`, preserving seconds-to-milliseconds and fractional-percent display.
- Empty buckets are omitted so the renderer presents gaps rather than invented zero values. Non-finite samples are ignored.
- Rendering uses `SimpleHeatmapChart` with zero animation duration. Hosts own collection, retention, timezone presentation policy, and refresh cadence.
