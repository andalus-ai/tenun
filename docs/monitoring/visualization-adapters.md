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
