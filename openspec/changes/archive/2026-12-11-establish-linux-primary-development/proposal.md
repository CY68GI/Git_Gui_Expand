# Proposal

## Why

The repository is Windows-first, while WSL Ubuntu 26.04 is available as a capable Linux environment but currently lacks the Flutter Linux toolchain and required GTK/C++ build packages. Moving all work to Linux can improve Linux-first development, but Flutter does not support building Windows desktop targets from a Linux host, so Windows validation cannot be discarded.

## What Changes

- Adopt a Linux-primary development topology: edit and run shared Flutter tests in a Linux ext4 workspace, build Linux packages on Linux, and validate Windows packages through Windows CI or a Windows VM.
- Keep `windows-latest` as the authoritative Windows build environment and preserve the existing tag-only Windows Release workflow for packaging and publishing.
- Add a Windows validation workflow for ordinary branch/pull-request checks so Windows compilation and Windows-only tests do not depend on creating a release tag.
- Add a Linux CI workflow that installs the pinned Flutter Linux toolchain and GTK/C++ dependencies, validates localization, runs shared tests, and builds a Linux desktop artifact.
- Separate cross-platform tests from Windows-only and Linux-only tests, including explicit handling for platform-specific golden images.
- Provide a reproducible Linux/WSL bootstrap path that uses an ext4 workspace and separate `.dart_tool/`, `build/`, and package caches from Windows.
- Document the Windows VM/CI acceptance checklist for folder selection, desktop shortcuts, Launcher, PortableGit, updates, Windows file-manager integration, and Windows release packaging.
- Document that unsupported cross-compilation, Wine-based Windows builds, and production release publishing from a Linux host are not part of this change.

## Capabilities

### New Capabilities

None. This change establishes developer tooling, CI, and documentation and does not alter application behavior.

### Modified Capabilities

None.

## Impact

- `.github/workflows/` for Linux validation, Windows validation, and the existing Windows Release flow.
- Test configuration and platform-specific test/golden organization under `test/`.
- Developer bootstrap and validation scripts under `tool/`.
- Linux, Windows, architecture, contribution, release, and user-facing build documentation.
- No product runtime behavior in `lib/` is intentionally changed.
