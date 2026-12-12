# Line chart interaction

## Hit testing
- Line points register typed, chart-owned payloads in the shared
  `CartesianHitTestIndex<T>`.
- Hit regions are generated from the same viewport coordinates used to paint
  each visible point. The payload retains the original source data index,
  including when the chart is zoomed to a subset of the series.
- Overlapping points use series order as hit-test priority; the later series
  wins when multiple series points occupy the same coordinate.
- The pointer position and hit regions use the chart painter's local coordinate
  space.

## Tooltip behavior
- Hover tooltips are enabled when the chart-level tooltip is shown and its
  trigger is `item` (the default); `none` and `axis` are not presented as point tooltips.
- The tooltip displays the point label, series name, and value. Tooltip
  precision and font size use the existing shared tooltip configuration.
- The feature adds no new chart configuration or callback API.
