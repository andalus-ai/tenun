# Chart rendering benchmarks

The opt-in widget benchmark covers Bar, Line, and Area charts at 1k, 10k,
and 50k points. Each case records static and explicitly animated modes.

## Run

```sh
flutter test test/chart_rendering_benchmark_test.dart \
  --dart-define=TENUN_RUN_RENDER_BENCHMARKS=true --reporter=expanded
```

The test is skipped during the normal suite so large data cases do not inflate
routine CI time. It reports initial widget/layout/paint time and the elapsed
time for six scheduled frame pumps. It deliberately has no hard timing
assertions: shared CI runners and the widget-test fake clock are not stable
performance environments.

## Interpretation

- Static is the baseline and must remain the default.
- Animated mode is opt-in; compare its six-frame pump cost with static for the
  same chart and point count.
- Compare like-for-like runs on the same machine, Flutter version, build mode,
  viewport, and warm-up state. Repeat runs and use medians rather than a single
  result.
- These widget-test timings are diagnostic only. They do not measure device
  raster time, actual display frame pacing, GPU work, or reliable allocations.
- For release decisions, run the same scenarios in a profile-mode benchmark
  app on representative low-, mid-, and high-tier devices. Capture
  `FrameTiming` (build/raster), memory/allocation profiles, and viewport
  resize behavior with DevTools. Record device, OS, Flutter/Dart versions,
  refresh rate, and benchmark commit.
- Do not introduce timing thresholds until repeatable device baselines exist.
  A regression budget should be derived from those baselines, not guessed.

## Scope and follow-up

This first harness establishes comparable Bar/Line/Area static-versus-animated
scenarios at the requested data sizes. It does not claim allocation counts,
resize timings, or production frame-rate results. Those require the profile
app/device instrumentation described above and should be added without making
the static/lite path depend on benchmark-only code.
