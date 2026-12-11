# Linux

## Status

Linux is the primary development host and is distributed as an AMD64 Debian
package for Debian/Ubuntu systems. The package contains the Flutter Linux
bundle, desktop entry, application icon, and a launcher that keeps writable user
data outside the root-owned installation directory.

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
bash tool/package_linux_deb.sh --tag vX.Y.Z
```

`tool/test_linux.sh` runs the shared suite and Linux-tagged smoke tests while
excluding `windows-only` and `golden-windows`. Windows goldens must never be
compared with Linux rasterization.

The build output is:

```text
build/linux/x64/release/bundle/
```

Linux CI uploads the bundle as a short-lived validation artifact. On `v*` tags,
Linux Release builds and verifies a DEB, uploads it to the GitHub Release, and
uploads the same asset to Gitee when the Gitee token is configured. WSLg can be
used for a development launch, but it does not validate Windows shell
integration.

## Installation

The release asset is named:

```text
git-gui-expand_<version>-1_amd64.deb
```

Install or remove it with:

```bash
sudo apt install ./git-gui-expand_<version>-1_amd64.deb
sudo apt remove git-gui-expand
```

The package installs:

```text
/usr/bin/git-gui-expand
/usr/lib/git-gui-expand/
/usr/share/applications/git-gui-expand.desktop
/usr/share/icons/hicolor/256x256/apps/git_gui_expand.png
```

Installed user data is stored under:

```text
${XDG_DATA_HOME:-$HOME/.local/share}/git_gui_expand/userdata
```

The launcher wrapper sets `GIT_GUI_EXPAND_DATA_ROOT` before starting the
Flutter application. An advanced user may override that environment variable.

## Preparation Already In Place

- Root-level `linux/` CMake and GTK runner.
- Application ID `com.cy68gi.git_gui_expand`.
- Reserved Linux application icon at
  `linux/icons/hicolor/256x256/apps/git_gui_expand.png`.
- Git command layer using process arguments and POSIX repository-relative
  paths.
- Linux smoke tests under `test/platform/linux/`.
- Linux folder selection through `zenity` and file opening through `xdg-open`.
- AMD64 DEB packaging with GTK/GLU/XZ dependency declarations.

## Known Gaps

- PortableGit, the native Windows Launcher, desktop-shortcut creation, and
  automatic update activation remain Windows-specific.
- Linux update installation currently directs users to the Release page rather
  than replacing a DEB through the Windows update helper.
- ARM64, RPM, AppImage, Flatpak, and distro repositories are not packaged.
- Minimum-window behavior and every Linux desktop environment remain less
  broadly tested than Windows.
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

Future Linux formats may add a portable TAR.GZ, ARM64 DEB, AppImage, or a
distribution repository, but they must preserve the XDG user-data boundary used
by the current DEB.
