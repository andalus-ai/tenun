# Focused chart-family entrypoints

The main `package:tenun/tenun.dart` entrypoint remains the compatibility import for the complete Apache-tier package. Focused family entrypoints let consumers depend on a narrower public surface when they only need one chart family.

## Current focused entrypoints

- `package:tenun/charts/bar/bar.dart`: configuration-driven BarChartWidget APIs, series/configuration types, and lightweight Bar/Stacked Bar widgets.
- `package:tenun/charts/line/line.dart`: configuration-driven LineChartWidget APIs, series/configuration types, and lightweight Line/Sparkline/Step widgets.

## API variants are not duplicate implementations by default

The configuration-driven widgets and lightweight dashboard widgets currently have different input models and feature surfaces. Keep both public APIs while consolidating their internal rendering primitives incrementally. Do not silently redirect one API to another or remove one because their names overlap.

## Compatibility rule

The root `tenun.dart` entrypoint re-exports the focused family libraries. Existing imports and symbol names therefore remain available. New family-specific APIs should be added to the relevant focused library and covered by an import-level test.
