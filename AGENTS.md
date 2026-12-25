# Repository guidance

Tenun package CI validates against the declared published `tenun_core` constraint. A separate latest-Core integration job checks compatibility against `andalus-ai/tenun_core` main; failures there must not make published-dependency validation non-reproducible. Do not commit `pubspec_overrides.yaml` or local path overrides. Both CI jobs must retain formatting (package job), analysis, and full tests; never weaken gates to accommodate integration failures.


## Purpose and ownership
- This repository owns the public Flutter charting package and Apache-tier chart implementations.
- `tenun_core` owns shared contracts, models, configuration primitives, registry abstractions, and rendering foundations.
- `tenun_pro` owns commercial chart implementations and commercial-only capabilities.
- Do not add a second implementation of a chart or shared primitive when an authoritative implementation already exists.
- Registration bundles in `tenun` must describe only chart types implemented and owned by the Apache/core package; Pro-only families belong in `tenun_pro` bundles.
- Do not publish empty shape bundles for chart families that are not implemented in this package.
- Keep the core registration bundle as the canonical ownership source for manifests; compatibility facades must not create duplicate ownership entries.

## Dependency rules
- Allowed: `tenun -> tenun_core`.
- Forbidden: `tenun_core -> tenun`, `tenun -> tenun_pro`, and runtime dependencies on Pro.
- Pro may depend on the published Tenun and Tenun Core packages.
- Do not commit local path dependency overrides to a publishable package manifest.

## API and compatibility
- Treat files under `lib/` as public only when exported by a documented entrypoint.
- Prefer focused entrypoints and explicit exports over broad accidental exports.
- Maintain a focused family barrel for each chart family being modularized; the root `tenun.dart` entrypoint should re-export those barrels to preserve compatibility.
- Add import-level tests whenever a focused family entrypoint is introduced or its exports change.
- Preserve existing public APIs unless a deliberate breaking change is documented.
- Mark deprecated compatibility APIs and provide migration guidance before removal.
- Keep chart configuration serializable, validated, and backward-compatible where practical.

## Shared rendering primitives
- Keep Cartesian grid and axis line geometry in `lib/charts/common/`; chart families provide their own bounds, positions, and paints.
- Do not duplicate shared canvas line-drawing mechanics across Cartesian chart painters.
- Preserve chart-specific tick calculation, orientation, labels, and visual styling in each family.

## Implementation quality
- Add or update tests for behavior and public exports.
- Test bundle membership and data-shape availability whenever chart-family ownership changes.
- Keep examples compiling against published package dependencies.
- Run `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos`, and `flutter test`.
- Do not claim validation passed unless the commands were actually run.

## Cartesian interaction primitives
- Use `CartesianHitTestIndex<T>` for shared local-coordinate rectangular hit testing across Cartesian chart families.
- Keep hit-test payloads typed and chart-family-owned; do not store geometry and payload together in loosely typed maps.
- Preserve existing public tooltip/callback payloads through compatibility adapters when migrating internal hit-test storage.
- Define pointer geometry in painter-local coordinates and reject non-finite coordinates or invalid bounds.

## Line chart interaction
- Reuse `CartesianHitTestIndex<T>` for line-point hit regions; do not add a
  separate point-selection index.
- Generate hit regions from the same viewport transforms as the painted points
  and retain original data indices across zoomed ranges.
- Keep line-point payloads owned by the Line renderer and keep tooltip
  presentation aligned with the existing shared `ChartTooltip` configuration.
- Keep hit testing in painter-local coordinates and clear/rebuild hit regions
  on every paint so animation, data, and viewport changes cannot leave stale
  geometry.

## Cartesian tooltip behavior
- Use `CartesianTooltipCard` for shared Bar/Line tooltip presentation; keep
  hit-test payloads and geometry owned by each chart renderer.
- Keep `item`, `axis`, and `none` trigger semantics distinct. Item mode
  selects one series item; axis mode groups all series at one category; none
  disables point tooltip interaction.
- Keep tooltip styling driven by the existing `ChartTooltip` configuration.


## Cartesian accessible interactions
- Route mouse hover and touch tap through the shared
  `CartesianInteractionSurface`; do not implement separate pointer behavior
  in individual Cartesian chart widgets.
- Keep keyboard navigation renderer-owned: expose stable hit-region selection
  methods rather than leaking chart payload types into shared UI code.
- Support arrow-key navigation, Enter/Space selection, Escape dismissal, and
  an accessible chart label/hint.
- Clear transient tooltips when the pointer exits or a tap occurs outside the
  chart; preserve touch-selected tooltips until another interaction dismisses
  them.

## Cartesian tooltip placement
- Keep tooltip placement policy shared across Cartesian chart families in
  `lib/charts/common/`; do not duplicate edge-flipping or viewport-clamping
  calculations in Bar and Line widgets.
- Convert painter-local hit anchors to overlay-local coordinates at the widget
  boundary. Keep painter hit testing local to the chart.
- Recompute placement from the current overlay viewport and measured tooltip
  size after resize, scroll, or orientation changes.
- Keep tooltip measurement and placement out of CustomPainter implementations.

## Cartesian tooltip overlay integration
- Use `CartesianTooltipOverlay` for Bar/Line tooltip placement; do not add
  chart-family-specific edge flipping, viewport clamping, or measurement.
- Convert chart-local hit anchors into the active overlay's local coordinates
  in the chart widget. Keep painter hit testing strictly chart-local.
- Keep the selected chart-local anchor so scroll and window-metric changes can
  refresh the overlay-local position without changing hit-test geometry.
- Measure and constrain tooltip content against the current overlay viewport;
  keep the overlay pointer-transparent.


## Reduced-motion and renderer policy
- Bar, Line, and Area renderers must resolve requested presets through `ChartAnimationPolicy.resolveForContext` before allocating controllers.
- Platform `MediaQueryData.disableAnimations` overrides every renderer-level animation request and must restore the zero-ticker static path.
- Re-evaluate the policy in `didChangeDependencies` so accessibility preference changes take effect without replacing chart configuration.

## TickerMode animation lifecycle
- Bar, Line, and Area chart controllers must pause with `ChartAnimationController.pause()` when `TickerMode` is disabled and resume from the preserved progress when enabled.
- Re-evaluate `TickerMode.of(context)` in `didChangeDependencies`; do not rely solely on muted tickers because elapsed animation time must not jump when a subtree becomes visible again.
- When a data/config replay occurs while the subtree is disabled, pause the newly scheduled animation immediately.

## Animated chart renderer integration
- Standard chart widgets default to static rendering; motion is opt-in through an explicit `ChartAnimationPreset` parameter.
- For animated CustomPainters, pass the same stable `Animation<double>` as `CustomPainter(repaint: ...)` and read its current value inside `paint`; do not rebuild the widget tree on every tick.
- Hit-test indexes derived from animated geometry must be rebuilt in the same paint pass so pointer and keyboard interaction match the visible frame.
- Keep data processing and geometry preprocessing outside animation tick callbacks wherever possible.
## Cartesian tooltip overlay efficiency
- Cache measured tooltip dimensions and remeasure only when the tooltip child
  or viewport constraints change.
- Coalesce pending post-frame measurements and guard callbacks against disposed
  State/RenderBox instances.
- Anchor-only pointer/scroll updates must reuse cached dimensions and update
  placement without scheduling a measurement.
- Keep measurement and overlay rebuild work out of chart painters and hit-test
  indexes.


## Area chart animation and geometry
- `AreaChartWidget` must default to `ChartAnimationPreset.none`; animation is explicitly opt-in.
- Animation ticks must repaint the `CustomPainter` directly. Do not call `State.setState` for animation frames.
- Area point transforms and line/fill paths are data/viewport geometry, not animation state: compute/cache them once per data/viewport pair and animate via canvas clipping/reveal.
- Invalidate cached area points when the viewport rectangle or chart data object changes; never reuse geometry across a changed data snapshot.
- Keep pointer/tooltip state updates separate from animation ticks.
## Cartesian animation rendering
- Drive Bar/Line animation ticks through CustomPainter(repaint: animation);
  do not call State.setState on every animation frame.
- Read the current animation value during paint rather than capturing a stale
  progress value when the widget was last built.
- Keep one animation controller per chart, never one per series.
- Preserve an explicit ticker-free static path with
  ChartAnimationPreset.none; do not allocate a ticker for zero-duration or
  disabled animation.
- Keep painter hit testing and geometry renderer-owned. Add benchmarks before
  splitting static and animated paint layers or introducing additional caches.


## Host-controlled visibility lifecycle
- Bar, Line, and Area chart widgets may accept an optional `ValueListenable<bool>` visibility signal supplied by a dashboard, tab, sliver, or viewport owner.
- Subscribe only while an animation controller exists. Static and reduced-motion charts must not retain visibility listeners or allocate visibility-specific runtime state.
- Combine visibility with `TickerMode`; animation may resume only when both are active. Visibility becoming true must not override a disabled `TickerMode`.
- Pause without resetting progress. On notifier replacement, detach from the previous notifier before attaching to the new one; always detach during disposal and when the effective animation policy becomes static.
- Do not add a mandatory visibility-detection dependency. The host owns visibility measurement and should update the signal only when the visible/hidden state changes.
## Visibility-aware animation lifecycle
- Visibility detection is application-owned and optional; do not add a mandatory visibility package or poll scroll/layout state from Tenun.
- An optional caller-supplied `ValueListenable<bool>` may indicate whether a chart is currently eligible to animate; a missing signal means visible.
- Pause at current progress whenever either visibility is false or `TickerMode` is disabled; resume only when both permit motion.
- Reduced-motion policy is authoritative and must preserve the ticker-free static path regardless of visibility.
- Subscribe only for an enabled animated chart, detach listeners when the signal changes and on disposal, and never do visibility work in paint callbacks.
- See `docs/architecture/chart-visibility-lifecycle.md` for the integration contract and verification matrix.
## Rendering performance benchmarks
- Keep rendering benchmarks opt-in; routine unit/widget CI must not pay the
  cost of 10k/50k point rendering scenarios.
- Compare Bar, Line, and Area at matching data sizes in both static and
  explicitly animated modes.
- Static rendering remains the baseline and the default. Do not add animation,
  controllers, or benchmark instrumentation to the lite/static path.
- Treat widget-test wall-clock timings as diagnostic only. Do not claim device
  frame pacing, raster performance, or allocation counts from them.
- Establish regression budgets only from repeatable profile-mode device
  baselines, with device/runtime/viewport metadata recorded.
- Keep benchmark-only dependencies and instrumentation out of production
  library code.

## Profile-mode device benchmark harness
- Keep the profile benchmark app isolated under `benchmark/profile_app/`; it may depend on the local Tenun package but must not add benchmark-only dependencies or runtime instrumentation to `lib/`.
- Use Flutter `FrameTiming` from a profile-mode app on physical devices for build/raster measurements. Widget-test stopwatch values are diagnostics only.
- Compare Bar, Line, and Area at matching 1k, 10k, and 50k point sizes in static and explicitly animated modes; static remains the default.
- Record device model, OS, Flutter/Dart versions, refresh rate, viewport, device pixel ratio, orientation, benchmark commit, warm-up, and repetition count with every baseline.
- Report distributions (at least median and p95) and frame-budget misses; never infer device performance or allocations from a single sample.
- Use DevTools Memory for heap/allocation profiling. FrameTiming does not provide allocation counts or complete GPU/process memory.
- Do not add hard performance gates until repeatable low-, mid-, and high-tier device baselines have been collected.


## Benchmark and sampling test ownership
- Keep correctness tests deterministic and fast; do not run timing benchmarks as ordinary unit tests.
- Tenun package tests must not import `benchmark_harness` unless it is declared as a Tenun dev dependency. Shared sampling algorithms belong to `tenun_core`; test their deterministic output contract without adding a second benchmark implementation here.
- Keep rendering/performance scenarios in the opt-in benchmark harnesses documented under `benchmark/` and `docs/`.


## Monitoring visualization adapters
- Adapt the renderer-neutral `tenun_core` MonitoringMetric contract; do not create duplicate metric, threshold, status, or trend models in Tenun.
- Keep monitoring KPI/status cards static and ticker-free by default. Collection, polling, streaming, retention, and alert delivery belong to host applications.
- A missing threshold policy must remain visually `unknown`; never infer healthy status.
- Trend direction is domain-dependent. Do not color rising as positive or falling as negative without an explicit metric interpretation policy.
- Reuse existing chart families for sparklines, gauges, and progress; do not implement parallel chart renderers.
- Expose monitoring functionality through a focused family barrel and the root compatibility entrypoint; add import-level/widget tests.
- See `docs/monitoring/visualization-adapters.md` for the M2 adapter contract.

 
## Monitoring history and comparison adapters
- Keep MonitoringMetric as the source contract; do not introduce a second metric/sample model.
- Use MonitoringTimeRange for explicit UTC filtering and MonitoringTimeRangePreset for common dashboard windows. The host owns the clock and selected range.
- Keep range selectors controlled and emit changes only; do not fetch, poll, or mutate the source snapshot.
- Use MonitoringHistoryReducer for deterministic bounded min/max envelope downsampling. Preserve first/last points and local extrema; do not average away spikes.
- Preserve source indices when reducing data so supplied percentile overlays remain aligned with the original sample snapshot.
- Previous-period comparison must be explicitly supplied by the host, filtered to the immediately preceding equal-duration window, and aligned by elapsed-time interpolation.
- Keep history preparation synchronous and immutable. `maxPoints` bounds rendered output, not source-sample traversal. Hosts may retain `MonitoringHistorySnapshot` only for the exact same metric object, range, and point budget; create a new snapshot when any input changes. Do not add hidden caches, timers, streams, or background work.
- Add tests for range boundaries, downsampling bounds/extrema, overlay index alignment, comparison interpolation, and empty windows.
- See docs/monitoring/visualization-adapters.md.


## Controlled line-chart selection
- Reuse `SimpleLineChart`'s existing hit testing and active-point painter state; do not add a second crosshair painter or point index.
- When exposing selection through an adapter, keep the host in control via a value plus change callback. Translate reduced/filtered indexes back to original source indexes in the adapter.
- Hover exit must emit a null selection. Interaction callbacks must remain optional so static/Lite charts allocate no extra work when unused.
- Keep point selection independent from tooltip visibility; hosts may observe selection with tooltips disabled.
## Monitoring distribution adapter
- Use `MonitoringDistributionChart` for a frequency view of the exact finite samples supplied by `MonitoringMetric`; do not histogram a line-chart downsample or create a second metric model.
- Reuse `MonitoringChartScale` for unit normalization and `SimpleBarChart` for rendering. Do not add a monitoring-only histogram painter.
- Keep bin count bounded (1–100), computation linear in source samples, and rendering static/ticker-free by default.
- Apply `MonitoringTimeRange` inclusively and include the maximum observation in the final bucket. Constant-valued inputs must use a non-zero domain.
- Hosts own collection, retention, aggregation, and refresh cadence; the adapter must not poll, subscribe, or mutate metric snapshots.


## Monitoring time heatmap
- Use `MonitoringTimeHeatmapChart` for recurring day/hour patterns; keep the aggregation reducer separate from rendering and reuse `SimpleHeatmapChart`.
- Group observations in UTC. Do not silently use the device timezone or change the meaning of a host-provided `MonitoringTimeRange`.
- Ignore non-finite observations, preserve inclusive range boundaries, and define `last` by timestamp rather than source-list order.
- Keep the matrix bounded to 366 days maximum and render with `Duration.zero` by default. Do not add timers, streams, polling, or hidden retention.
- Reuse `MonitoringChartScale`; never create a monitoring-only heatmap painter or duplicate unit conversion.


## Monitoring streaming adapter
- Keep ingestion and scheduling host-owned. Tenun monitoring widgets consume
  immutable Core metric snapshots; do not subscribe to streams or add timers.
- Use MonitoringMetricWindow.snapshot as the immutable revision boundary.
  Reuse the snapshot between revisions and publish a new chart metric only
  when the revision changes.
- Convert with snapshot.toMetric(baseMetric: ...) to retain metadata while
  replacing the sample window. Rebuild MonitoringHistorySnapshot whenever
  the metric snapshot identity changes.
- Keep history reduction bounded by maxPoints and render through the existing
  Lite chart family. Do not add a monitoring-specific painter.
- The published dependency job must use a Core release that includes every
  imported monitoring contract. Do not weaken CI or commit path overrides to
  make latest-Core integration pass.
