# Cartesian tooltip placement

Bar and Line tooltips share a viewport-aware placement policy through
`CartesianTooltipPlacement`.

## Coordinate contract

- The anchor, viewport rectangle, and returned top-left offset must use one
  coordinate space (normally the root overlay's local coordinates).
- Hit testing remains chart-local. Convert a selected chart-local anchor to
  overlay-local coordinates at the widget boundary; do not change painter
  geometry to accommodate overlay placement.
- Prefer the lower-right side of the anchor, flip horizontally or vertically
  when that side would overflow, then clamp to a safe viewport margin.
- Invalid or non-finite geometry must never leak into layout offsets.

## Sizing and responsive behavior

Callers provide the measured tooltip size and the current overlay viewport.
Recompute placement when either changes, including window resizing, scrolling,
or orientation changes. Keep measurement and placement out of chart painters.

The resolver is deliberately UI-geometry-only: it does not depend on chart
payloads, tooltip content, or chart family configuration.
