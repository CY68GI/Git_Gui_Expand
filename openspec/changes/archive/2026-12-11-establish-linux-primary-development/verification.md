# Verification Evidence

Date: 2026-12-03

## Linux Primary Host

- Ubuntu 26.04.1 LTS on WSL 2, x86_64, ext4 checkout at
  `/home/hppc_wsl/src/Git_Gui_Expand`.
- `tool/bootstrap_linux_dev.sh` completed twice. The repeat run reported the
  pinned apt packages and Flutter/Node/OpenSpec versions as already installed.
- `tool/check_linux_dev_environment.sh` passed with zero failures and zero
  warnings after dependency resolution and Linux build generation.
- Flutter 3.47.9, Dart 3.13.7, Linux toolchain, and Linux desktop device were
  successful in `flutter doctor -v`. Android and Chrome were absent and are not
  target prerequisites. The command later waited on network-dependent tail
  checks until the explicit 120-second timeout.
- Localization catalogs passed with 778 keys across English, Simplified Chinese,
  and Traditional Chinese. Both localization script/source validators passed.
- `flutter analyze --no-pub` passed with no issues.
- `bash tool/test_linux.sh` passed all 308 shared/Linux tests.
- `flutter build linux --release` succeeded.
- `.dart_tool/package_config.json` contained no `/mnt/c` or Windows drive-file
  package roots.
- The release bundle survived an eight-second WSLg launch smoke run until the
  deliberate timeout. Non-fatal GPU/cursor-theme warnings were observed; no
  Flutter fatal startup error was reported.

## Windows Native Host

- Localization catalogs, script validation, and source validation passed.
- `flutter analyze --no-pub` passed with no issues.
- `pwsh -File tool/test_windows.ps1` passed all 386 shared/Windows tests,
  including the existing Windows raster golden baselines.
- `flutter build windows --release` succeeded and produced the existing
  `git_gui_expand.exe`, `GitGuiExpandLauncher.exe`, Flutter runtime, and asset
  layout under `build/windows/x64/runner/Release`.
- Windows packaging, Launcher, PortableGit, update, shortcut, environment, and
  repository-boundary tests passed as part of the Windows partition.

## Repository And Contracts

- All 19 Windows golden files were moved without byte changes and are partitioned
  under `test/goldens/windows/`.
- `tool/test_partition_validator.dart` reported `isValid: true`.
- Workflow positive/negative contract tests passed.
- `openspec validate establish-linux-primary-development --strict` passed.
- `openspec validate --specs --strict` passed all 13 specs.
- `git diff --check` passed.
- Changed Dart files passed formatter verification with zero changes.
- No product runtime file under `lib/` changed.
- Generated `test/failures/` differential images from an earlier stale-copy test
  run were removed.

## Deferred Remote Verification

Task 5.4 requires a test-branch push before the new GitHub Linux and Windows
validation workflows can be observed remotely. No production or test-branch
push was authorized by the current request, so remote workflow execution remains
the only deferred check. Local validation evidence is recorded above instead.
