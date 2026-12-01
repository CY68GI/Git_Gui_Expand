# Tasks

## 1. Release Inventory And Local Retention

- [x] 1.1 Verify the current branch, commit, release tags, GitHub `v0.12.0` assets, and local `dist/` filenames; record which three files are the latest standard, PortableGit, and runtime packages.
- [x] 1.2 Create the ignored `release-archive/v0.12.0/` directory and copy or download the three retained assets; verify every archive is complete and readable.
- [x] 1.3 Generate `SHA256SUMS.local.txt`, record whether each file came from GitHub or a local build, and verify the checksum file by re-hashing all three assets.
- [x] 1.4 Confirm the exact resolved paths of all old `dist/` archives, split parts, and staging directories before deletion; abort if any path escapes the repository workspace.

## 2. Platform Documentation And Historical Material

- [x] 2.1 Create `docs/platforms/README.md`, `windows.md`, `linux.md`, and `macos.md` from the current roadmap; verify the platform status and build prerequisites match the existing project documentation.
- [x] 2.2 Update every README/document reference from `docs/PLATFORM_ROADMAP.md` to the new platform index and verify no stale roadmap links remain.
- [x] 2.3 Document the future `lib/core/platform/{windows,linux,macos}/` boundary and planned `test/platform/` convention without creating implementation files; verify the documentation clearly states Linux and macOS runtime code is outside this change.
- [x] 2.4 Move the unreferenced `TEST_REPORT_0.9.7.md`, `TEST_REPORT_0.9.8.md`, `TEST_REPORT_0.9.9.md`, and `docs/test-repository/README.md` into `docs/archive/test-reports/`; verify all repository references resolve after the move.

## 3. Ignore Rules And Workspace Cleanup

- [x] 3.1 Add `/release-archive/`, `/RELEASE_NOTES.md`, and `/test/failures/` to `.gitignore`; verify representative generated paths are reported as ignored.
- [x] 3.2 Delete the historical `dist/` contents and obsolete release staging directory after archive verification; verify only the ignored `release-archive/` copy remains.
- [x] 3.3 Run `flutter clean` and remove any remaining regenerable `build/` or Flutter ephemeral content; verify `build/` and `.dart_tool/` no longer retain historical artifacts.
- [x] 3.4 Restore development state with `flutter pub get` and `flutter gen-l10n`; verify dependency resolution and generated localization files succeed without altering checked-in source unexpectedly.

## 4. Integration Verification

- [x] 4.1 Run `flutter analyze`, the complete Flutter test suite, localization validators, and `openspec validate --specs --strict`; verify all checks pass after documentation and cleanup changes.
- [x] 4.2 Verify `windows/`, `linux/`, and `macos/` remain at repository root and that no application code, platform runner, release workflow, or test implementation was changed by this cleanup.
- [x] 4.3 Verify the working tree contains only expected documentation, ignore-rule, and OpenSpec change files, and confirm the local release archive is ignored and complete.

## Workflow Follow-up

- Review the cleanup result before committing or pushing it.
- Archive this change only after implementation and verification are complete.
