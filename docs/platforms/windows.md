# Windows

## Status

Windows 10 and Windows 11 are the active development and release targets.

## Toolchain

- Flutter 3.47.x and Dart 3.13.x.
- Visual Studio with the **Desktop development with C++** workload.
- Git 2.40 or newer for repository commands and Flutter Windows builds.

## Current Implementation

- Root-level `windows/` Flutter runner.
- Native `GitGuiExpandLauncher.exe` for version switching, restart, and startup rollback.
- Version layout under `versions/<version>` with `current-version.txt`.
- Portable application data under `userdata/`.
- Windows folder selection through PowerShell WinForms.
- Windows `.lnk` desktop shortcut support.
- Optional pinned PortableGit runtime with reversible user/system PATH integration.
- Windows ICO with rounded-rectangle application artwork.
- `.github/workflows/windows-release.yml` builds and uploads standard, PortableGit, and runtime ZIPs on `v*` tags.

## Build And Package

```powershell
flutter pub get
flutter analyze
flutter test
flutter build windows --release
.\tool\package_windows_release.ps1 -Tag v0.12.0
```

## Release Policy

- GitHub contains all binary variants.
- Gitee retains only the current and previous standard Windows packages.
- PortableGit and independent runtime packages are available from GitHub.
