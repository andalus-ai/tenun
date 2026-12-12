# Cartesian accessible interactions

## Input behavior
- Mouse hover and touch tap use the same painter-local hit-test path.
- Touch selection does not depend on hover events and remains visible until a
  subsequent chart interaction or an outside tap dismisses it.
- Mouse exit and outside taps dismiss transient tooltip overlays.

## Keyboard behavior
- Focus the chart surface and use arrow keys to move between available hit
  regions. Navigation wraps at either end.
- Enter or Space selects the current region; if no region is selected, it
  selects the first.
- Escape dismisses the tooltip.
- Bar and Line renderers retain ownership of hit-region ordering and selection;
  the shared surface receives only a count and an index callback.

## Accessibility
- Each surface exposes a chart label and concise keyboard/touch instructions.
- Shared interaction code does not depend on chart-family payload models.
