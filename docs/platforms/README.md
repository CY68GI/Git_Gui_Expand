# Platform Guide

Git GUI Expand keeps Flutter's standard root-level platform directories. Do not move them beneath a shared `platforms/` directory: Flutter's build tooling expects `windows/`, `linux/`, and `macos/` at the repository root.

| Platform | Status | Native directory | Primary guide |
| --- | --- | --- | --- |
| Windows | Active and released | `windows/` | [Windows](windows.md) |
| Linux | Next development target; not yet implemented | `linux/` | [Linux](linux.md) |
| macOS | Retained but deferred | `macos/` | [macOS](macos.md) |

## Shared Requirements

- Flutter 3.47.x and Dart 3.13.x for source builds.
- Git 2.40 or newer for repository operations.
- Application settings, logs, update data, managed runtimes, and launcher state stay outside opened repositories.
- Repository changes remain Git-command based and pass through the operation plan.

## Future Platform Boundaries

When Linux implementation begins, platform-specific OS integration should be grouped under a Dart-side adapter boundary:

```text
lib/core/platform/
  windows/
  linux/
  macos/
```

Platform tests can later be grouped under `test/platform/`. These directories are intentionally not created by the workspace-preparation change because it adds no runtime platform code.

Existing business services should remain in `lib/core/services` and `lib/features`; only OS-specific behavior such as directory pickers, external application launching, shortcuts, executable naming, and update backends belongs in platform adapters.
