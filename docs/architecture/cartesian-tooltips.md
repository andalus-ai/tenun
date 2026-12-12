# Cartesian tooltip behavior

## Shared presentation
- Bar and Line use `CartesianTooltipCard` for consistent value rows, markers,
  typography, background, border, padding, and radius.
- Renderers own hit testing and produce typed chart-family payloads. The shared
  card is presentation-only and does not depend on chart data models.
- Tooltip colors and dimensions honor the existing `ChartTooltip` settings;
  text style and font size use the existing text-style configuration.

## Trigger semantics
- `item`: show the hovered data item. For grouped Bar charts, the selected
  series is shown without aggregating neighboring series.
- `axis`: show values from all series at the selected category. Line charts
  use a vertical category band so the pointer does not need to sit directly on
  a line point; Bar charts aggregate the category's grouped bars.
- `none`: disable point tooltip interaction.
- Existing configuration and callback payload contracts remain unchanged.
