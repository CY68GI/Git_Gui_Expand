# Windows

## Status

Windows 10 and Windows 11 x64 are the active shipped runtime and release
targets. Development is Linux-primary, but the Windows Flutter runner and all
Windows-native behavior must be built and validated on Windows.

Windows CI is the automated fallback for compilation and tests. A Windows VM or
physical PC remains mandatory for interactive release acceptance.

## Native Toolchain

- Flutter 3.47.9 and Dart 3.13.7.
- Visual Studio with the **Desktop development with C++** workload.
- Git 2.40 or newer.
- PowerShell for Windows-specific validation, packaging, and release tools.
- A Windows-owned `.dart_tool`, `build`, Pub cache, and Flutter installation.

Do not set up Windows as a cross-compilation target from WSL. Do not share
generated directories or caches with the Linux checkout.

## Build And Validate

From a native Windows checkout:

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

The test script runs shared and Windows-tagged tests while excluding
`linux-only` and `golden-linux`. Windows build output is:

```text
build\windows\x64\runner\Release\
```

Create a distributable package only after validation:

```powershell
.\tool\package_windows_release.ps1 -Tag v0.13.1
```

## CI And VM Fallback

`.github/workflows/windows-ci.yml` runs on ordinary pushes and pull requests
with read-only repository permissions. It performs localization validation,
analyzer, shared/Windows tests, and a Windows release-build smoke check without
portable-runtime publication, Release uploads, or Gitee secrets.

Use this workflow, or a Windows VM/physical PC, when the primary Linux host
cannot perform native Windows validation. A green Linux build does not waive
Windows CI.

For assets that require native shell interaction, complete the
[Windows acceptance checklist](../WINDOWS_ACCEPTANCE_CHECKLIST.md). It covers
the folder picker, Explorer/default-app behavior, shortcut, Launcher restart and
rollback, PortableGit PATH integration, updater, and package inspection.

## Current Implementation

- Root-level `windows/` Flutter runner.
- Native `GitGuiExpandLauncher.exe` for version switching, restart, startup
  health checks, and rollback.
- Version layout under `versions/<version>` with `current-version.txt`.
- Portable application data under `userdata/`.
- Windows folder selection through PowerShell WinForms.
- Windows `.lnk` desktop shortcut support.
- Optional pinned PortableGit runtime with reversible user/system PATH
  integration.
- Windows ICO with rounded-rectangle application artwork.

## Release Policy

Only `.github/workflows/windows-release.yml`, triggered by a `v*` tag, packages
and publishes Windows releases. The matching
`.github/workflows/linux-release.yml` publishes the Linux DEB. The Windows
workflow builds the standard package, PortableGit package, and independent
runtime package.

- GitHub contains all binary variants.
- Gitee retains the current and previous standard Windows packages and Linux
  DEBs.
- PortableGit and independent runtime packages are available from GitHub.
- Windows CI and the interactive checklist must pass before a release is
  declared complete.

Release publication still requires fresh explicit consent for the production
repository, tag, remote, assets, and force behavior under
[Release Checklist](../RELEASE_CHECKLIST.md). A successful workflow run is not
remote-write consent.

## Unsupported Workflows

- Building Windows from Linux or WSL.
- Using Wine as a release builder or interactive-acceptance substitute.
- Publishing production Windows releases from WSL.
- Using a Linux-only test result in place of Windows acceptance.
