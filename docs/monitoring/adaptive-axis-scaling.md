# Adaptive numeric chart scaling

Line and Area charts use `ChartScale` to compute a readable Y domain and ticks from
the visible raw data. Scaling is a presentation transform: source values,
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

## Example

```dart
LineChartConfig(
  series: latencySeries,
  yAxisConfig: const ChartAxisConfig.linear(label: 's'),
)
```

A sample value of 0.18 is plotted as 180 and the axis unit resolves to `ms`.
The tooltip still reports 0.18 in the original data unit. Area charts use the
same scale for their line, fill geometry, grid, and labels.

For fractions, configure `ChartAxisConfig.percent()`; a raw value of 0.75 is
plotted and labeled as 75%.

## Domain modes

`ChartScaleMode.auto` is the default and fits the data.
`ChartScaleMode.zeroBased` includes zero for magnitude comparisons.
`ChartScaleMode.fixed` honors supplied bounds.

## Performance

The scale is calculated once per widget build from the already visible index
range. The painter receives an immutable scale object. No additional animation
controller, timer, stream, or per-frame data scan is introduced.
