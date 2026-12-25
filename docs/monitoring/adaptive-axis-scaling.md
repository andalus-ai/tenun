# Adaptive numeric chart scaling

Line, Area, and Scatter charts share the common `charts/common/chart_scale.dart` `ChartScale` utility to compute readable Y domains
and ticks from their data. Scaling is a presentation transform: source values,
tooltips, hit-test payloads, and application callbacks remain in original units.

## Behavior

- Automatic domains fit the visible values with modest padding and do not
  force zero. This is suitable for latency, temperature, and other metrics
  where small changes matter.
- Explicit `yAxisConfig.min` / `max` and legacy `maxY` remain respected.
- `AxisScaleType.percent` maps fractional values to 0–100 and labels the axis
  in percent.
- An axis label of `s` is displayed in milliseconds when all visible values
  are below one second.
- Large values are compacted to k, M, and B display units.
- Negative and constant-valued series are supported.
- Tick positions, grid lines, and labels share the same computed tick set.
- Area fills use the zero-value baseline when zero is inside the domain; otherwise
  the fill closes at the nearest visible boundary.
- Scatter point rendering, hit-testing, and horizontal grid positions share the
  same transformed Y domain. Zoom and pan retain raw data coordinates, and
  visible tick intervals are recalculated for the zoomed viewport.

## Example

```dart
LineChartConfig(
  series: latencySeries,
  yAxisConfig: const ChartAxisConfig.linear(label: 's'),
)
```

A sample value of 0.18 is plotted as 180 and the axis unit resolves to `ms`.
The tooltip still reports 0.18 in the original data unit. Area charts use the
same scale for their line, fill geometry, grid, and labels. Scatter charts
apply the same presentation transform to point coordinates and grid placement;
their zoom/pan state and tooltip payloads remain in raw data units.

For fractions, configure `ChartAxisConfig.percent()`; a raw value of 0.75 is
plotted and labeled as 75%.

## Domain modes

`ChartScaleMode.auto` is the default and fits the data.
`ChartScaleMode.zeroBased` includes zero for magnitude comparisons.
`ChartScaleMode.fixed` honors supplied bounds.

## Performance

The scale is calculated once per widget build from chart data. Painters receive
an immutable scale object; scatter reuses that object for point painting, hit
testing, and grid placement. No additional animation
controller, timer, stream, or per-frame data scan is introduced.
