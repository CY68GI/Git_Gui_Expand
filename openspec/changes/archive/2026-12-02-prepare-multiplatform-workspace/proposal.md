# Proposal

## Why

The repository now contains several gigabytes of generated build output, historical release archives, temporary release staging, and obsolete documentation. Starting Linux work in that state would make platform-specific assets and future Linux build artifacts difficult to distinguish from source and from the current Windows release.

## What Changes

- Keep the Flutter-standard top-level platform directories `windows/`, `linux/`, and `macos/`; do not wrap or relocate them.
- Establish an ignored local `release-archive/v0.12.0/` that retains the latest standard Windows package, the latest PortableGit package, and its matching independent runtime package.
- Remove historical local release packages, split parts, release staging directories, build outputs, test caches, and other regenerable artifacts after the retained release files are verified.
- Organize platform documentation under `docs/platforms/` while preserving the existing Windows, Linux, and macOS notes.
- Move unreferenced historical test reports and the old test-repository documentation into `docs/archive/test-reports/`.
- Extend `.gitignore` for local release archives, generated release notes, and temporary Golden failure output.
- Document the future Linux platform-adapter and test boundaries without adding Linux implementation code in this change.
- Leave `lib/features`, existing `lib/core/services`, and the current test tree in place because their current structure is not blocking Linux work.

## Capabilities

### New Capabilities

None. This is a repository-maintenance, documentation, and development-workspace change with no product-behaviour delta. The change sets `skip_specs: true`.

### Modified Capabilities

None. Existing portable-storage, Git-runtime, operation-safety, localization, and review requirements remain unchanged.

## Impact

- Local generated directories such as `build/`, `dist/`, `.dart_tool/`, and Flutter ephemeral output.
- A new ignored local `release-archive/` directory.
- `docs/platforms/`, `docs/archive/test-reports/`, and documentation links.
- `.gitignore` and development documentation.
- No Dart application code, tests, platform runners, release workflows, Git behaviour, or remote Release assets are changed by this plan.
