# Shared Cartesian axis label layout

## Ownership

`CartesianAxisLabelPainter` centralizes low-level text measurement and painting for Cartesian axis labels. It accepts an already formatted label, an anchor coordinate, a `TextStyle`, and horizontal/vertical alignment.

## Family responsibilities

Bar and Line continue to own:
- tick selection and visible-range logic;
- numeric/category value formatting;
- axis-specific style and color configuration;
- conversion from data/tick positions to canvas coordinates;
- orientation-specific positioning.

The helper only performs text layout and alignment around the supplied anchor. It does not choose ticks, infer labels, or own chart configuration.

## Adoption

The configured Bar painter uses the helper for vertical and horizontal category/value labels. The configured Line painter uses it for its category and numeric labels. This removes duplicated `TextPainter` setup and anchor arithmetic without changing the chart-family label policies.

## Compatibility

Internal rendering refactor only. Public configuration, widget, and export APIs are unchanged.
