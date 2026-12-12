# Repository guidance

## Purpose and ownership
- This repository owns the public Flutter charting package and Apache-tier chart implementations.
- `tenun_core` owns shared contracts, models, configuration primitives, registry abstractions, and rendering foundations.
- `tenun_pro` owns commercial chart implementations and commercial-only capabilities.
- Do not add a second implementation of a chart or shared primitive when an authoritative implementation already exists.

## Dependency rules
- Allowed: `tenun -> tenun_core`.
- Forbidden: `tenun_core -> tenun`, `tenun -> tenun_pro`, and runtime dependencies on Pro.
- Pro may depend on the published Tenun and Tenun Core packages.
- Do not commit local path dependency overrides to a publishable package manifest.

## API and compatibility
- Treat files under `lib/` as public only when exported by a documented entrypoint.
- Prefer focused entrypoints and explicit exports over broad accidental exports.
- Preserve existing public APIs unless a deliberate breaking change is documented.
- Mark deprecated compatibility APIs and provide migration guidance before removal.
- Keep chart configuration serializable, validated, and backward-compatible where practical.

## Implementation quality
- Add or update tests for behavior and public exports.
- Keep examples compiling against published package dependencies.
- Run `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos`, and `flutter test`.
- Do not claim validation passed unless the commands were actually run.
