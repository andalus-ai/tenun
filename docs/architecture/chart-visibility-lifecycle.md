# Chart visibility and animation lifecycle

## Goal

Allow dashboard and scroll-container owners to pause animated charts when they are not meaningfully visible, without making visibility detection a mandatory cost for every chart.

## Non-goals

- Do not add a mandatory visibility-detection package to Tenun.
- Do not poll layout, scroll position, or visibility from paint callbacks.
- Do not allocate controllers, tickers, listeners, or timers for static charts.
- Do not treat Flutter `TickerMode` as automatic viewport visibility detection.
- Do not make animation necessary to understand a data change.

## Lifecycle precedence

The effective animation state is the conjunction of:

1. The chart requested an enabled animation preset with a positive duration.
2. The shared reduced-motion policy permits motion.
3. The nearest `TickerMode` is enabled.
4. An optional caller-supplied visibility signal is visible.

Reduced motion is authoritative: when enabled, render the final/static state and do not allocate animation controllers, even if the visibility signal is visible.

When either TickerMode or the optional visibility signal becomes inactive, pause at the current progress. When both become active again, resume from the preserved progress. A data/config replay while inactive must remain paused.

## Visibility integration contract

- Visibility is opt-in and supplied by the application/dashboard; Tenun does not infer it by inspecting arbitrary scrollables.
- The signal is a caller-owned `ValueListenable<bool>` whose value means that the chart should currently animate.
- The widget subscribes only while mounted and removes the listener when the signal changes or the widget is disposed.
- A missing signal means visible, preserving existing behavior.
- A false signal pauses animation and autoplay; a true signal resumes only if reduced-motion policy and TickerMode also permit it.
- Visibility changes are discrete lifecycle events. They must not trigger layout measurement or data preprocessing.
- Static charts do not subscribe to a visibility signal because they have no animation work to pause.

## Dashboard integration

Applications with viewport knowledge may adapt their existing sliver/list visibility mechanism into a `ValueListenable<bool>` and pass it to a chart. The adapter owns intersection thresholds, scroll subscriptions, and disposal. This keeps Tenun independent of a particular visibility package and lets applications choose their own threshold/debounce policy.

For coarse subtree lifecycle, applications should continue to use Flutter `TickerMode`. It is a complementary mechanism, not a substitute for viewport intersection detection.

## Required verification

- Visible -> hidden freezes progress; hidden -> visible resumes from the same progress.
- TickerMode disabled and visibility false are both respected, in either order.
- Replays while inactive do not start ticking.
- Reduced motion wins over visibility and TickerMode and keeps the zero-ticker static path.
- Replacing the visibility listenable detaches the old listener.
- Disposing a chart detaches listeners and disposes its controller.
- No visibility listener is installed for a static/disabled animation.
- Pro autoplay and 3D scene animation follow the same precedence without coupling 2D and 3D renderers.
