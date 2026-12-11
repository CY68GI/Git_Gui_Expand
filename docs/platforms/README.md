# Platform Guide

Git GUI Expand keeps Flutter's standard root-level platform directories. Do not move them beneath a shared `platforms/` directory: Flutter's build tooling expects `windows/`, `linux/`, and `macos/` at the repository root.

| Platform | Status | Native directory | Primary guide |
| --- | --- | --- | --- |
| Windows | Active shipped runtime and release target | `windows/` | [Windows](windows.md) |
| Linux | Primary development host; AMD64 DEB release for Debian/Ubuntu | `linux/` | [Linux](linux.md) |
| macOS | Retained but deferred | `macos/` | [macOS](macos.md) |

## Shared Requirements

- Flutter 3.47.9 and Dart 3.13.7 for source builds.
- Git 2.40 or newer for repository operations.
- Each target is built and tested on its native host; Linux does not
  cross-compile Windows.
- Windows CI is required for Windows compilation and tests, and Windows
  interaction still needs a VM or physical PC.
- Linux Release builds an AMD64 DEB and publishes it to GitHub and Gitee.
- Linux and Windows checkouts keep separate `.dart_tool`, `build`, and package
  caches.
- Application settings, logs, update data, managed runtimes, and launcher state stay outside opened repositories.
- Repository changes remain Git-command based and pass through the operation plan.

See [Development Environments](../DEVELOPMENT_ENVIRONMENTS.md) for bootstrap,
workspace, cache, validation, and test-boundary details.

## Future Platform Boundaries

When further Linux implementation begins, platform-specific OS integration should be grouped under a Dart-side adapter boundary:

```text
lib/core/platform/
  windows/
  linux/
  macos/
```

Linux smoke tests and desktop packaging assets currently live under
`test/platform/linux/` and `packaging/linux/`.

Existing business services should remain in `lib/core/services` and `lib/features`; only OS-specific behavior such as directory pickers, external application launching, shortcuts, executable naming, and update backends belongs in platform adapters.
