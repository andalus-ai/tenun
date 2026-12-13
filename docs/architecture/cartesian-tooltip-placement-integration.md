# Cartesian tooltip placement integration

Bar and Line widgets now use the shared `CartesianTooltipPlacement` resolver
through `CartesianTooltipOverlay`.

## Coordinate flow

1. The chart painter receives pointer/touch coordinates in chart-local space.
2. The chart renderer retains the selected hit anchor in that same local space.
3. The chart widget converts the anchor through global coordinates into the
   active overlay's local coordinate space.
4. The overlay measures the rendered tooltip and resolves a viewport-safe
   top-left position using the current overlay constraints.

Painter hit testing remains chart-local; overlay geometry never enters a
`CustomPainter`.

## Responsive behavior

- The overlay remeasures its content after layout and constrains its maximum
  width/height to the current viewport's safe area.
- The placement resolver recalculates when overlay constraints change.
- Bar and Line retain the chart-local anchor and refresh its overlay-local
  position when the nearest Scrollable moves or window metrics change.
- The tooltip is pointer-transparent and does not intercept chart interaction.

## Ownership

`CartesianTooltipPlacement` owns edge flipping and clamping.
`CartesianTooltipOverlay` owns measurement and overlay layout.
Chart widgets own chart-to-overlay coordinate conversion and tooltip content.
Chart painters own hit regions and chart-local anchors.
