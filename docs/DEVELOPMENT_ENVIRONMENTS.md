# Development Environments

Git GUI Expand uses a Linux-primary development topology while continuing to
ship and validate the Windows desktop application on Windows hosts. Shared code
is developed and tested on Linux, each native target is built on its own host,
and Windows release publication remains a separate, consent-gated operation.

## Host boundaries

| Work | Primary host | Required validation |
| --- | --- | --- |
| Shared Dart and Flutter development | Ubuntu/WSL on ext4 | Analyzer, localization checks, shared and Linux test tags |
| Linux desktop build | Linux | `flutter build linux --release` |
| Windows desktop build | Windows | Windows CI, or a Windows VM/PC for local checks |
| Interactive Windows acceptance | Windows VM or physical PC | [Windows acceptance checklist](WINDOWS_ACCEPTANCE_CHECKLIST.md) |
| Release packaging and publication | Linux and Windows release workflows | Tag-only Linux DEB and Windows Release workflows plus fresh remote-write consent |

Flutter does not cross-compile the Windows desktop runner from Linux. Linux
hosts build only Linux artifacts. Windows CI and a Windows VM are the fallback
when the primary Linux development machine cannot run Windows-native behavior.

## Linux workspace

Use Ubuntu 26.04 x86_64 with the checkout and generated build data on the Linux
filesystem, for example `$HOME/src/Git_Gui_Expand`. A checkout under `/mnt/c`
is a Windows-mounted directory: it is suitable for inspection, but it is not a
supported primary build workspace because file metadata, permissions, locking,
and Flutter/Git cache behavior differ from native Linux and are substantially
slower.

Create a separate Linux checkout instead of moving or sharing generated
directories from a Windows checkout:

```bash
mkdir -p "$HOME/src"
git clone git@github.com:CY68GI/Git_Gui_Expand.git "$HOME/src/Git_Gui_Expand"
cd "$HOME/src/Git_Gui_Expand"
```

Carry work between checkouts with commits, patches, or another explicit Git
transfer. Do not copy `.dart_tool/`, `build/`, or package caches between hosts.
The Linux `origin` must be the actual remote; a local clone from `/mnt/c` is not
an equivalent replacement because its `origin` points at the Windows path.

## Bootstrap and environment check

The pinned versions and apt packages are declared in
[`tool/linux_development_manifest.json`](../tool/linux_development_manifest.json).
The bootstrap installs Flutter 3.47.9, Dart 3.13.7, native Node/npm, OpenSpec
2.2.0, and the GTK/C++/CMake/Ninja packages. It keeps the Linux SDK under
`$HOME/development/flutter` and does not modify a Windows Flutter SDK.

From the ext4 checkout:

```bash
bash tool/bootstrap_linux_dev.sh
source "$HOME/.config/git_gui_expand/linux_env.sh"
bash tool/check_linux_dev_environment.sh
flutter doctor -v
```

The bootstrap is idempotent. It reuses the pinned SDK only when the archive
revision matches, installs missing apt packages, and reports already-satisfied
components on a repeat run. Set `GIT_GUI_NONINTERACTIVE=1` only in an
environment with passwordless sudo. The script also accepts the scoped override
variables `LINUX_FLUTTER_SDK`, `LINUX_NODE_ROOT`, `LINUX_LOCAL_BIN`,
`GIT_GUI_FLUTTER_ARCHIVE_URL`, and `GIT_GUI_LINUX_MANIFEST` when the standard
paths or download source cannot be used.

Run the check from a clean shell after sourcing the environment file. It fails
when a required tool, native version, GTK3 development file, or ext4 placement
is missing. It also rejects generated paths whose `package_config.json` still
contains Windows-mounted package roots.

## Native Git and command resolution

Inside WSL, use Linux-native executables and paths. Confirm that tool resolution
does not silently select Windows shims:

```bash
command -v git flutter dart node npm openspec
git --version
flutter --version
```

Every path should be a Linux path. Do not invoke `/mnt/c/.../git.exe`,
PowerShell, `cmd.exe`, or a Windows Flutter launcher from the Linux build shell.
The application invokes `git` by name, so the Linux shell must resolve the
Linux Git CLI before running tests or builds. Normal Git operations use Git
itself; generated files and application data are not substitutes for a Git
workflow.

## Separate generated directories and caches

Each host owns its generated state. Never share, symlink, or copy these between
the Windows and Linux checkouts:

| State | Windows checkout | Linux ext4 checkout |
| --- | --- | --- |
| Dart package state | `.dart_tool/` | `.dart_tool/` |
| Flutter build output | `build/` | `build/` |
| Pub cache | `%LOCALAPPDATA%\Pub\Cache` | `$HOME/.cache/pub` |
| Flutter SDK | Windows Flutter installation | `$HOME/development/flutter` |
| Node/OpenSpec | Windows installation | `$HOME/development/node-v24.19.0-linux-x64` and `$HOME/.local/bin` |

`flutter pub get` rewrites package roots for the current host. Sharing
`.dart_tool` can therefore produce invalid absolute paths. The bootstrap sets
`PUB_CACHE` to the Linux-owned cache; do not point it at `/mnt/c` or a Windows
user cache. If generated Linux state was accidentally sourced from Windows,
remove only that host-local generated directory and regenerate it rather than
trying to repair package paths in place.

## Linux validation commands

After sourcing the Linux environment file:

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

The Linux worktree runs shared tests plus the Linux-tagged smoke suite and
excludes `windows-only` and `golden-windows`. It must not compare Linux
rasterization with Windows golden images. The build output is
`build/linux/x64/release/bundle/`. Linux CI uploads the bundle as a short-lived
validation artifact. Linux Release packages the AMD64 DEB and publishes it on a
`v*` tag.

WSLg may be used for an exploratory launch of the Linux executable. Linux
desktop behavior is not a substitute for the Windows acceptance checklist.

## Windows validation

Use a separate Windows checkout with a Windows-owned `.dart_tool`, `build`, and
build cache. The native Windows host requires:

- Flutter 3.47.9 and Dart 3.13.7.
- Visual Studio with the **Desktop development with C++** workload.
- Git 2.40 or newer.
- PowerShell for the Windows validation and packaging scripts.

Run the host-specific gate from the Windows checkout:

```powershell
flutter pub get
flutter gen-l10n
dart run tool/generate_l10n_registry.dart
dart run tool/validate_localizations.dart --arb-dir lib/l10n --report build/l10n_untranslated.json
dart run tool/validate_localization_scripts.dart lib/l10n
dart run tool/validate_localization_source.dart
flutter analyze
pwsh -File tool/test_windows.ps1
flutter build windows --release
```

`tool/test_windows.ps1` excludes `linux-only` and `golden-linux`. Windows CI is
the authoritative automated fallback when the primary Linux host has no Windows
build capability. A Windows VM or physical PC is still required for interactive
shell integration, Launcher, updater, PortableGit, and file-manager acceptance.
See [the Windows guide](platforms/windows.md) and the
[acceptance checklist](WINDOWS_ACCEPTANCE_CHECKLIST.md).

## Validation workflows

Ordinary pushes and pull requests run two read-only workflows:

- `.github/workflows/linux-ci.yml` installs the pinned Linux toolchain, runs
  localization checks, analyzer, shared/Linux tests, and
  `flutter build linux --release`, then uploads the resulting bundle.
- `.github/workflows/windows-ci.yml` runs localization checks, analyzer,
  shared/Windows tests, and `flutter build windows --release` without Release
  publication or secrets.

Only `.github/workflows/windows-release.yml` and
`.github/workflows/linux-release.yml`, both triggered by a `v*` tag, publish
Releases. The Linux workflow publishes the DEB to GitHub and Gitee; the Windows
workflow publishes the native Windows assets. Neither validation workflow is
production write consent. Both native jobs are required checks before release
evidence is complete.

## Windows/WSL test-repository mapping

The canonical test boundary remains the exact Windows test checkout and its
canonical remote:

| Host view | Path |
| --- | --- |
| Windows | `C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_GUI_Expand_Test_Repository` |
| WSL read-only view of the same checkout | `/mnt/c/Data/ChatGPT_Files/ChatGPT_Codex_Files/Git_Gui_Expand_Test_Repository` |

WSL may inspect that same physical checkout through the `/mnt/c` mapping. The
currently approved Git identity guard and test pre-authorization are scoped to
the exact Windows path and Windows execution context. Do not run functional,
destructive, integration, Stash-deletion, remote-history, or remote-write tests
from WSL merely because the mounted path resolves to the same directory.

Before any test mutation on Windows, verify both the exact repository path and
`origin`, then run the guard:

```powershell
dart run tool/test_repository_guard.dart
```

A future native Linux test checkout requires a separate, explicit test-boundary
change that names the Linux path, canonical remote, ownership/safe-directory
behavior, and destructive-test authorization. Never use the production
repository or its remotes as a destructive test target.

## Unsupported workflows

The following are intentionally unsupported:

- Windows cross-compilation from a Linux or WSL host.
- Wine as a Windows release builder or acceptance substitute.
- Producing or publishing production Windows releases from WSL.
- Sharing `.dart_tool`, `build`, Pub caches, Flutter SDKs, or Node/OpenSpec
  installations between Windows and Linux hosts.
- Treating a mounted Windows path as a native Linux test boundary.
- Using a green Linux job to waive Windows CI or interactive Windows acceptance.

Release evidence must come from native hosts. Every production push, tag,
remote-history change, or Release asset upload still requires fresh explicit
user consent under [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md).
