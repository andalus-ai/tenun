# Shared Cartesian grid and axis primitives

## Ownership

`CartesianGridPainter` is the low-level canvas drawing owner for conventional Cartesian grid lines and left/bottom axes in the Apache Tenun package.

Chart families retain responsibility for:
- plot bounds and coordinate transforms;
- tick and category position calculation;
- horizontal/vertical chart orientation;
- labels, formatting, and family-specific styling;
- data painting, hit testing, and interaction behavior.

The shared helper receives already-calculated canvas coordinates and a `Paint`. It deliberately does not depend on Bar or Line configuration types and does not move tier-neutral contracts into the Tenun package.

## Adoption

The configured Bar and Line painters now use the shared grid and axis primitives. Bar's horizontal layout keeps its own geometry calculation; it can pass its calculated positions to the same helper when migrated in a follow-up.

## Compatibility

This is an internal implementation refactor. Public widget/configuration APIs and the `tenun_core` dependency direction are unchanged.
