# Tenun package boundaries

## Responsibility
`tenun` is the public Flutter charting package for Apache-tier chart widgets, standard chart families, basic interaction integration, and application-facing composition.

## Dependency direction
```
Application -> tenun -> tenun_core
Application -> tenun_pro -> tenun -> tenun_core
```

The arrows represent allowed package dependencies. Core must never depend on this package or Pro. Tenun must never depend on Pro.

## Ownership rules
- Chart implementations belong to exactly one tier and one authoritative package.
- Shared chart primitives and contracts belong in `tenun_core` only when they are genuinely tier-neutral.
- Commercial chart implementations, commercial registration bundles, and commercial-only services belong in `tenun_pro`.
- A core chart may be reused by Pro through its public API; do not copy its implementation.
- Tier ownership must be documented in the chart catalog and covered by boundary tests.

## Public API policy
- `package:tenun/tenun.dart` is the stable broad entrypoint.
- Focused entrypoints may be added for tree-shaking and discoverability.
- Internal implementation files under `lib/src` are not public API.
- Pro-only APIs must not be newly exported from the core entrypoint.
- Existing legacy exports require a migration plan and tests before removal.

## Compatibility
The Dart SDK lower bound and `tenun_core` dependency must remain compatible with the versions declared by the package. CI validates dependency resolution using published package constraints.
