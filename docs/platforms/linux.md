# Linux

## Status

Linux is the next development target. The Flutter platform directory is retained and the application has not yet been validated on Linux.

This workspace-preparation change does not add Linux runtime implementation.

## Toolchain

- Flutter 3.47.x and Dart 3.13.x.
- Git 2.40 or newer installed on the system.
- A native Linux build host with GTK 3 and standard Flutter Linux dependencies, typically including:

```text
clang
cmake
ninja-build
pkg-config
libgtk-3-dev
liblzma-dev
```

## Existing Preparation

- Root-level `linux/` CMake and GTK runner.
- Application ID `com.cy68gi.git_gui_expand`.
- Reserved Linux application icon at `linux/icons/hicolor/256x256/apps/git_gui_expand.png`.
- Existing Git command layer primarily uses process arguments and POSIX repository-relative paths.

## Known Gaps

- Folder selection is currently Windows-only.
- Desktop shortcut creation is currently Windows-only.
- PortableGit installation and runtime activation are Windows-specific.
- Automatic update and native Launcher behavior are Windows-specific.
- Update asset selection currently targets Windows packages.
- Linux CI, `.desktop` packaging integration, and release packaging do not yet exist.
- Linux minimum window size and file-manager integration have not been verified.

## Planned Boundary

When implementation starts, Linux OS integration should live under `lib/core/platform/linux/`, with related tests under `test/platform/`. The standard Flutter `linux/` runner remains at repository root.

## Initial Distribution Direction

Prefer a portable writable-directory TAR.GZ before considering AppImage or sandboxed package formats, because application-owned data must remain in the software installation root.
