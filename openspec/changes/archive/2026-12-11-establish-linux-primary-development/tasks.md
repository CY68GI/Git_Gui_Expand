# Tasks

## 1. Linux Primary Toolchain And Workspace

- [x] 1.1 Add a pinned Linux development manifest containing Flutter 3.47.9, Dart 3.13.7, the required apt packages, native Node/npm, and OpenSpec 2.2.0; verify the manifest can be parsed and matches the versions used by Windows CI.
- [x] 1.2 Add an idempotent `tool/bootstrap_linux_dev.sh` that validates Ubuntu/WSL prerequisites, installs the declared GTK/C++/CMake/Ninja packages, installs the pinned Linux Flutter SDK under an ext4 path, and installs native Node/npm/OpenSpec without modifying the Windows Flutter SDK; verify with `bash -n` and a repeat run that reports already-satisfied components.
- [x] 1.3 Add `tool/check_linux_dev_environment.sh` to report OS/WSL filesystem, Flutter/Dart, CMake/Ninja/Clang, GTK3, pkg-config, Git, Node, OpenSpec, and whether the checkout or generated caches still point at `/mnt/c`; verify it fails for missing prerequisites and passes after bootstrap.
- [x] 1.4 Document the Linux-primary ext4 workspace, native Git workflow, separate Windows/Linux `.dart_tool` and `build` directories, pub-cache ownership, and Windows/WSL test-repository path mapping in `docs/DEVELOPMENT_ENVIRONMENTS.md` and the Linux platform guide; verify every documented command from a clean shell.

## 2. Platform Test Partitioning

- [x] 2.1 Define explicit `windows-only`, `linux-only`, `golden-windows`, and `golden-linux` test tags in `dart_test.yaml`, leaving untagged tests as the shared suite; verify tag discovery and invalid-tag failure behavior.
- [x] 2.2 Tag PowerShell/PotableGit packaging, Launcher, Windows shortcut, Windows update, Windows folder-picker, and Windows system-integration tests as Windows-only, replacing implicit `return` skips where practical; verify the Windows-tagged suite runs all applicable tests on Windows.
- [x] 2.3 Move or split platform-dependent golden assertions so Windows goldens are tagged `golden-windows` and no Linux CI run compares against Windows rasterization; verify each golden file belongs to exactly one platform tag and Windows golden results remain unchanged.
- [x] 2.4 Add a Linux shared-suite command and a minimal Linux platform smoke suite under `test/platform/linux/`; verify workspace-relative paths, Git invocation, font enumeration fallback, and portable data path behavior on WSL without running Windows-only tests.
- [x] 2.5 Add automated checks that fail if a Windows-only workflow attempts Linux tests or a Linux workflow omits required tag exclusions; verify the checks catch intentionally incorrect tag commands.

## 3. Linux And Windows Validation CI

- [x] 3.1 Add `.github/workflows/linux-ci.yml` for push/pull-request validation with Ubuntu packages, Flutter 3.47.9, localization generation/validation, analyzer, shared/Linux tests, and `flutter build linux --release`; upload the Linux build as a workflow artifact and verify the workflow contains no Release-publishing step.
- [x] 3.2 Add `.github/workflows/windows-ci.yml` for push/pull-request validation using `windows-latest`, Flutter 3.47.9, localization validation, analyzer, shared/Windows tests, and a Windows build smoke check; verify it does not require tag creation, PortableGit publication, or Gitee secrets.
- [x] 3.3 Keep `.github/workflows/windows-release.yml` tag-only and preserve the existing Windows release, PortableGit, GitHub/Gitee upload, and retention behavior; verify the workflow contains no branch/pull-request trigger and its existing contract tests still pass.
- [x] 3.4 Add dependency caching and concurrency cancellation to both validation workflows without sharing Windows and Linux caches; verify cache keys include OS, Flutter version, and `pubspec.lock` hash.
- [x] 3.5 Extend workflow contract tests to verify Linux CI builds Linux, Windows CI builds Windows, only the tag workflow publishes Releases, and ordinary validation jobs have read-only repository permissions; verify the tests fail for simulated incorrect workflow text.

## 4. Windows VM/CI Acceptance And Documentation

- [x] 4.1 Add a Windows acceptance checklist covering native folder selection, file reveal/default-app opening, desktop shortcut, Launcher restart/rollback, PortableGit activation, update flow, Windows file-manager behavior, and Windows release packaging; verify it is referenced by the release checklist.
- [x] 4.2 Update `docs/RELEASE_CHECKLIST.md`, `docs/CONTRIBUTING.md`, `docs/ARCHITECTURE.md`, `docs/platforms/windows.md`, `docs/platforms/linux.md`, and all three READMEs to describe Linux-primary development, native-host builds, required CI checks, and the Windows VM/CI fallback; verify internal documentation links and three-language terminology.
- [x] 4.3 Document that WSL may access the existing canonical Windows test repository through the same physical path, while a future native Linux host requires a separate explicit test-boundary change; verify no instructions imply that production repositories may be used for destructive testing.
- [x] 4.4 Document unsupported options explicitly: Windows cross-compilation from Linux, Wine as a release builder, production releases from WSL, and sharing generated build/cache directories between hosts; verify the Windows release checklist still requires fresh production remote-write consent.

## 5. Integration Verification

- [x] 5.1 On WSL, run the bootstrap/check scripts, `flutter doctor -v`, localization validators, analyzer, shared/Linux tests, and `flutter build linux --release`; verify the resulting executable launches under WSLg and no Windows paths appear in the Linux `.dart_tool/package_config.json`.
- [x] 5.2 On Windows, run localization validators, analyzer, shared/Windows tests, and `flutter build windows --release`; verify the existing portable release structure and Windows-only behavior are unchanged.
- [x] 5.3 Run `openspec validate --specs --strict`, `openspec validate establish-linux-primary-development --strict`, `git diff --check`, and the complete Windows quality gate; verify every command passes and no product runtime file under `lib/` changed.
- [x] 5.4 After explicit approval for a test branch push, observe both GitHub validation workflows and verify Linux and Windows jobs pass without publishing a Release; if remote testing is not approved, record local command evidence and leave remote validation as the only deferred check.

## Workflow Follow-up

- Review the completed development-environment and CI changes before committing.
- Obtain explicit approval before any production source push or Release upload.
- Archive this change only after local validation and any approved remote CI verification are complete.
