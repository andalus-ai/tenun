# Chart rendering benchmarks

Tenun keeps two separate benchmark layers:

1. **Widget diagnostics** in `test/chart_rendering_benchmark_test.dart` compare
   Bar, Line, and Area at 1k, 10k, and 50k points. They are opt-in and are not
   device performance measurements.
2. **Profile-mode device harness** in `benchmark/profile_app/` emits Flutter
   `FrameTiming` records from a real app. Use this for build/raster frame
   comparisons and repeatable device baselines.

## Widget diagnostic run

```sh
flutter test test/chart_rendering_benchmark_test.dart \
  --dart-define=TENUN_RUN_RENDER_BENCHMARKS=true --reporter=expanded
```

This test is skipped during the normal suite so large data cases do not inflate
routine CI time. It reports initial widget/layout/paint time and the elapsed
time for six scheduled frame pumps. It deliberately has no hard timing
assertions: shared CI runners and the widget-test fake clock are not stable
performance environments.

## Profile-mode device run

The profile app is an isolated Flutter application with a path dependency on
this checkout. It does not add benchmark dependencies or instrumentation to
the published Tenun package.

```sh
cd benchmark/profile_app
flutter create --project-name tenun_profile_benchmark \
  --platforms=android,ios,macos .
flutter pub get
flutter devices
flutter run --profile -d <device-id>
```

If the platform runner already exists, do not rerun `flutter create`. Use a
physical device for release-quality measurements; simulator/emulator results
are useful for development but must be labeled accordingly.

In the app, select each chart family, point count, and mode. Keep the viewport
and device orientation fixed while comparing static and animated runs. Press
**Restart sample**, allow the chart to settle, then collect a consistent
measurement window. The console emits:

- `TENUN_BENCHMARK_META`: fields to complete with Flutter version, device,
  refresh rate, viewport, and device pixel ratio.
- `TENUN_SAMPLE_START`: chart family, point count, mode, and sample number.
- `TENUN_FRAME_TIMING`: per-frame build, raster, total-span, and vsync
  overhead durations in microseconds.

Capture console output for each run. Discard startup/warm-up frames and compare
the same number of steady-state frames across repeated runs. Report median,
p95, and the percentage of frames exceeding the device's frame budget. For
refresh rate (r), the nominal frame budget is (1000/r) milliseconds; do
not assume every device runs at 60 Hz.

## Memory and allocation profiling

Use Flutter DevTools Memory alongside the same profile-mode scenarios. Record
heap/RSS snapshots before warm-up, after warm-up, and after the measurement
window. Inspect allocation profiles for chart-owned objects and compare static
and animated modes at identical data sizes. Do not infer allocation counts
from frame timings or widget-test stopwatch output. Record whether memory
settles after chart disposal and garbage collection; distinguish Dart heap from
process RSS and GPU/engine memory.

## Measurement protocol

- Static is the baseline and must remain the default.
- Animated mode is opt-in; compare it with static for the same chart and point
  count.
- Run at least five measured repetitions after one warm-up run; report medians
  and p95 values rather than a single result.
- Compare like-for-like device model, OS, Flutter/Dart version, build mode,
  refresh rate, viewport, device pixel ratio, orientation, and benchmark
  commit.
- Test representative low-, mid-, and high-tier physical devices before
  establishing regression budgets.
- Keep device measurements separate from widget-test diagnostics.
- Do not introduce hard timing thresholds until repeatable device baselines
  exist. Derive regression budgets from measured baselines, not guesses.

## Scope

The device harness currently covers Bar, Line, and Area at 1k, 10k, and 50k
points in static and explicitly animated modes. It emits frame timing data but
does not automatically collect memory profiles, normalize device metadata, or
enforce performance thresholds. Those remain measurement/reporting tasks, not
claims made by the harness.
