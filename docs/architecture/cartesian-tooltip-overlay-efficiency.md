# Cartesian tooltip overlay efficiency

The shared tooltip overlay measures its rendered child only when measurement
inputs change, rather than scheduling a post-frame callback on every rebuild.

## Measurement lifecycle

- The first constrained layout schedules the initial measurement.
- A replacement tooltip child schedules a new measurement after its layout.
- A viewport constraint change schedules a new measurement because the available
  content size may have changed.
- Anchor-only updates recalculate placement immediately from the cached size and
  do not schedule another measurement.
- Measurement callbacks are coalesced and check that the State and RenderBox are
  still mounted before reading geometry.

## Performance boundary

Pointer movement and scroll-driven anchor updates may rebuild the lightweight
placement layer, but they do not repaint chart data or remeasure unchanged
tooltip content. Hit testing remains in painter-local coordinates.

## Validation

Widget tests cover viewport-edge placement, narrow viewport constraints, and
anchor repositioning while retaining the same tooltip child.
