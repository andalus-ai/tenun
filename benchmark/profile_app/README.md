# Tenun profile benchmark app

This is a standalone Flutter app for measuring Tenun chart frame timings on
physical devices. It is intentionally outside the published package's
production library and has no additional package dependencies beyond Flutter
and the local Tenun checkout.

Generate platform runners in a temporary Flutter project so the checked-in
benchmark manifest and local path dependency are not overwritten:

```sh
flutter create --project-name tenun_profile_benchmark \
  --platforms=android,ios,macos /tmp/tenun_profile_runner
cp -R /tmp/tenun_profile_runner/android .
cp -R /tmp/tenun_profile_runner/ios .
cp -R /tmp/tenun_profile_runner/macos .
flutter pub get
flutter run --profile -d <device-id>
```

The app emits structured `TENUN_*` JSON records to the Flutter console.
Select Bar, Line, or Area; select 1k, 10k, or 50k points; and compare static
with explicitly animated mode. Use the root `benchmark/README.md` protocol
for warm-up, repetitions, device metadata, frame-budget interpretation, and
DevTools memory profiling.

Do not commit generated platform/build files unless a future change explicitly
makes this benchmark app a maintained, checked-in runnable example. The root
Tenun package CI should continue to validate the library independently of this
optional device harness.
