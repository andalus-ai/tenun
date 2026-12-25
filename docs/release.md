# Release process

Tenun is published to pub.dev using GitHub Actions trusted publishing (OIDC).
Do not store a pub.dev token in GitHub Actions secrets.

## One-time pub.dev setup

Configure a trusted publisher for the `tenun` package at
https://pub.dev/packages/tenun/admin:

- Publisher: GitHub Actions
- Repository: `andalus-ai/tenun`
- Workflow: `.github/workflows/publish.yml`
- Environment: leave unset unless this repository explicitly adopts a protected GitHub environment.

## Publish a release

1. Update `version` in `pubspec.yaml` and add the matching entry to `CHANGELOG.md`.
2. Merge the release commit to `main`.
3. Confirm the main-branch CI passes and that the package can resolve its published dependencies.
4. Create and push an annotated version tag matching the package version (for example, `v0.1.4`).
5. The tag workflow verifies the tag/version match, resolves dependencies, analyzes the package, runs tests, performs `dart pub publish --dry-run`, and publishes using the configured OIDC trusted publisher.
6. Verify the published version and package metadata on pub.dev before updating downstream consumers.

Publishing is irreversible in normal circumstances. Never create a release tag until the version, changelog, CI, dependency availability, and trusted-publisher configuration have been checked.
