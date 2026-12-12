# Tenun chart bundle ownership

## Package responsibilities

- `tenun_core` owns shared chart contracts, configuration and data-shape metadata, registry abstractions, and rendering foundations.
- `tenun` owns Apache-tier chart implementations and the registration bundles that expose those implementations.
- `tenun_pro` owns commercial chart implementations and commercial-only registration bundles.

The dependency direction remains `tenun -> tenun_core` and `tenun_pro -> tenun + tenun_core`. The core package must not import either package above it, and the Apache package must not import Pro.

## Bundle rules

1. `coreChartsBundle` is the canonical ownership list for the Apache chart families.
2. `allChartsBundle` is a compatibility facade over that list; it must not be treated as an independent source of chart ownership.
3. Shape bundles are derived by filtering the core registration list against supported data-shape families.
4. A shape with no core-owned chart registrations is omitted. Returning an empty bundle suggests a capability exists when it does not.
5. Commercial chart families are registered by the matching `tenun_pro` entrypoint and must not be described as Pro capabilities by the Apache bundle factory.
6. Manifests use the canonical core bundle for ownership metadata, preventing duplicate `core` / `all_core` membership for the same chart type.

## Compatibility

Keep the historical `allChartsBundle` facade and existing chart registration names while migrating consumers. Removing legacy registration paths or moving chart source files requires a separate compatibility and migration review. This milestone changes only inaccurate bundle availability and ownership metadata; it does not remove chart implementations or public compatibility files.

## Validation expectations

- Core bundles contain no Pro-only chart types.
- Every exposed shape bundle is non-empty.
- Unsupported core shapes return no bundle.
- The public API and existing JSON rendering tests continue to pass.
