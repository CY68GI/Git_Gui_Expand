# macOS

## Status

The Flutter macOS directory is retained for future work. macOS is not currently built, tested, or released.

This workspace-preparation change does not add macOS runtime implementation.

## Existing Preparation

- Root-level `macos/` Xcode project and Flutter runner.
- Bundle identifier `com.cy68gi.gitGuiExpand`.
- Rounded-rectangle AppIcon asset set.
- Standard Flutter macOS window and menu scaffolding.

## Required Toolchain

- Flutter 3.47.x and Dart 3.13.x.
- Xcode with the matching macOS SDK.
- Git 2.40 or newer installed on the system.
- Developer ID signing and notarization infrastructure for public distribution.

## Known Gaps

- Folder selection and file-reveal behavior have not been implemented for macOS.
- Current sandbox entitlements do not yet establish the required user-selected file access and network-client permissions.
- Security-scoped bookmarks or an explicit non-sandbox distribution decision are required for persistent repository access.
- Intel and Apple Silicon build targets have not been validated.
- Update and Launcher behavior are Windows-specific.
- macOS CI, signing, notarization, and release packaging do not yet exist.

## Planned Boundary

Future macOS OS integration should live under `lib/core/platform/macos/`, with platform-specific tests under `test/platform/`. The standard Flutter `macos/` runner remains at repository root.
