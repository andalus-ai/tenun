# Cartesian animation rendering

Bar and Line chart animations are driven by the animation listenable attached to their CustomPainter. The chart widget is no longer rebuilt for every animation tick.

## Rendering lifecycle

- Each chart owns one ChartAnimationController, not one controller per series.
- The painter reads the current animation value during paint.
- CustomPainter(repaint: animation) schedules paint directly when the value changes; it does not call State.setState for every frame.
- Data/config changes still replay the chart's entrance/update preset.
- Replacing the widget's preset disposes the old controller before creating the replacement.

## Standard and Lite usage

The Bar, Line, and Area widgets default to static rendering. This ticker-free path is the recommended Lite/default choice; consumers opt into motion only when it adds value by passing an explicit animation preset:

```dart
BarChartWidget(
  config: config,
  animationPreset: ChartAnimationPreset.none,
)

LineChartWidget(
  config: config,
  animationPreset: ChartAnimationPreset.none,
)
```

The shared ChartAnimationController resolves the none preset before allocating an AnimationController, so the static path creates no ticker. Other presets remain available for chart-specific entrance motion.

## Performance boundaries

- No per-frame chart widget rebuild.
- One animation controller per chart.
- No animation controller per data series.
- Static mode has no ticker.
- Painters remain responsible for drawing and hit-region geometry.

This milestone optimizes widget rebuild overhead. It does not yet split static axes/grid layers from animated data layers; that is a separate profiling-led optimization so the library does not add layers without benchmark evidence.
