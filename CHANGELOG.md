## 0.1.5

- Migrate to material_ui
- Add monitoring time bucket heatmap chart
- Add monitoring distribution chart
- Add monitoring chart scale


## 0.1.4

- Integrate revisioned immutable monitoring window snapshots with the monitoring time-series adapter.
- Use the public tenun_core.dart API barrel for monitoring contracts.
- Require tenun_core 0.1.5 for the revisioned snapshot API.

## Unreleased

- Preserve missing, invalid, and non-finite area-chart observations as gaps; retain valid zero values and source-aligned tooltip slots.

- Break line and area paths at missing, invalid, and non-finite observations while preserving valid zero samples.

- Add a static monitoring time-bucket heatmap adapter using the existing Lite heatmap renderer.

- Add a static monitoring KPI card backed by tenun_core monitoring contracts.
- Add a Lite monitoring time-series adapter with threshold, min/max, moving-average, and supplied percentile overlays.
- Add shared unit-aware axis scaling for latency, percentages, and large values.
- Add controlled monitoring time-range presets, bounded min/max history downsampling, and previous-period comparison.
- Export monitoring adapters through focused and root entrypoints.

## 0.1.1

- Add documentation
- Bump tenun_core version to 0.1.0
- Remove publish_to: none

## 0.1.2

- Change FontWeight from custom enum to dart ui FontWeight

## 0.1.3

- Change FontWeight again
