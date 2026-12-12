# Cartesian hit-testing contracts

## Ownership

`CartesianHitTestIndex<T>` is the shared low-level owner for local-coordinate
rectangular hit-test regions. Renderers provide geometry and typed payloads;
the index does not know chart series, axis semantics, tooltip formatting, or
business data.

## Ordering

- Hit-test regions use the chart painter's local coordinate space.
- The most recently added overlapping entry wins for `firstAt`, matching
  common painter order (last painted shape is visually on top).
- `allAt` returns all overlapping entries in insertion/paint order.
- Non-finite pointer coordinates and invalid bounds are ignored.

## Migration

Bar chart hit regions now use typed `_BarHitData` payloads rather than
unstructured maps. The existing tooltip callback continues to receive its
legacy `Map<String, dynamic>` shape through an adapter, preserving behavior.
Line chart point interaction can adopt the same index in a follow-up without
introducing another hit-test mechanism.
