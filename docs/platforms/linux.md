# Linux

## Status

Linux is the primary development and Linux build-validation host. The Flutter
Linux runner is retained and the Linux release bundle is built in CI, but Linux
desktop distribution and native shell integration are not yet supported.
Windows remains the shipped runtime target.

This workspace-preparation work does not add Linux product runtime behavior.

## Host Setup

Use Ubuntu 26.04 x86_64, either natively or through WSL, with the repository on
an ext4 filesystem. Do not use a `/mnt/c` checkout as the primary Linux build
workspace.

The pinned toolchain is declared in
[`tool/linux_development_manifest.json`](../../tool/linux_development_manifest.json):

- Flutter 3.47.9 and Dart 3.13.7.
- Git 2.40 or newer, resolved from the Linux installation.
- Native Node 24.19.0, npm 11.17.0, and OpenSpec 2.2.0.
- GTK 3, Clang, CMake, Ninja, pkg-config, and the other packages listed in the
  manifest.
- A Linux-owned Pub cache at `$HOME/.cache/pub`.

From an ext4 checkout, bootstrap and verify the host:

```bash
bash tool/bootstrap_linux_dev.sh
source "$HOME/.config/git_gui_expand/linux_env.sh"
bash tool/check_linux_dev_environment.sh
flutter doctor -v
```

The bootstrap is idempotent and installs only missing components. See
[Development Environments](../DEVELOPMENT_ENVIRONMENTS.md) for workspace,
cache-ownership, Git, and native-command details.

## Validation

Run the Linux gate after sourcing the environment file:

```bash
flutter doctor -v
flutter pub get
flutter gen-l10n
dart run tool/generate_l10n_registry.dart
dart run tool/validate_localizations.dart --arb-dir lib/l10n --report build/l10n_untranslated.json
dart run tool/validate_localization_scripts.dart lib/l10n
dart run tool/validate_localization_source.dart
flutter analyze
bash tool/test_linux.sh
flutter build linux --release
```

`tool/test_linux.sh` runs the shared suite and Linux-tagged smoke tests while
excluding `windows-only` and `golden-windows`. Windows goldens must never be
compared with Linux rasterization.

The build output is:

```text
build/linux/x64/release/bundle/
```

Linux CI uploads that bundle as a short-lived validation artifact. It does not
create a Release or publish assets. WSLg can be used for an exploratory launch,
but it does not validate Windows shell integration or replace Windows
acceptance.

## Preparation Already In Place

- Root-level `linux/` CMake and GTK runner.
- Application ID `com.cy68gi.git_gui_expand`.
- Reserved Linux application icon at
  `linux/icons/hicolor/256x256/apps/git_gui_expand.png`.
- Git command layer using process arguments and POSIX repository-relative
  paths.
- Linux smoke tests under `test/platform/linux/`.

## Known Gaps

- Folder selection and file-manager integration are not implemented for Linux.
- Desktop shortcuts, PortableGit, the native Launcher, and automatic update
  activation are Windows-specific.
- The Linux artifact has not been packaged as a supported distribution or
  tested as a supported end-user runtime.
- Linux release packaging, `.desktop` integration, and minimum-window behavior
  remain future work.
- The approved functional/destructive test boundary is still Windows-only.

## Test Repository Boundary

Under WSL, the existing Windows test checkout is visible at:

```text
/mnt/c/Data/ChatGPT_Files/ChatGPT_Codex_Files/Git_GUI_Expand_Test_Repository
```

That mounted path is the same physical Windows checkout and may be inspected.
It does not inherit destructive-test or remote-write permission for Linux
execution. The current guard and pre-authorization are scoped to the exact
Windows path and Windows context. A native Linux test checkout requires a
separate explicit test-boundary change; never use a production repository as a
destructive target.

## Unsupported Workflows

- Building the Windows runner from Linux.
- Using Wine as a Windows build or release-acceptance substitute.
- Producing or publishing production Windows releases from WSL.
- Sharing `.dart_tool`, `build`, Pub caches, or SDK installations with Windows.

## Future Platform Boundary

Linux OS integration should live under `lib/core/platform/linux/`, with related
tests under `test/platform/linux/`. The standard Flutter `linux/` runner remains
at the repository root.

For eventual Linux distribution, prefer a portable, writable-directory TAR.GZ
before AppImage or sandboxed package formats because application-owned data must
remain in the software installation root.
