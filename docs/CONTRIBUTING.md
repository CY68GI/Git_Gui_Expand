# Contributing Safely

The root [`AGENTS.md`](../AGENTS.md) contains the binding project invariants. This document summarizes the development workflow; if the two differ, `AGENTS.md` controls.

## Development environments

Development is Linux-primary. Windows and Debian/Ubuntu AMD64 are released
runtime targets. Use a Linux ext4 checkout for shared development and Linux/DEB
validation, and a separate native Windows checkout for Windows builds and
interactive acceptance.

Start with [Development Environments](DEVELOPMENT_ENVIRONMENTS.md). It defines
the pinned bootstrap, native Git resolution, ext4 workspace, host-owned
`.dart_tool`/`build`/Pub caches, native-host build commands, and Windows/WSL
fallback.

Do not cross-compile Windows from Linux, use Wine as a release builder, publish
production releases from WSL, or share generated directories between hosts.
Linux CI and Windows CI are required validation, but neither workflow replaces
the interactive Windows acceptance checklist.

## Validation gate

Before considering a source change complete, run the native-host gate for each
affected target:

```bash
# Linux ext4 checkout
bash tool/bootstrap_linux_dev.sh
source "$HOME/.config/git_gui_expand/linux_env.sh"
bash tool/check_linux_dev_environment.sh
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
desktop-file-validate packaging/linux/deb/git-gui-expand.desktop
```

```powershell
# Native Windows checkout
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

Shared tests are untagged. Platform CI excludes the opposite native tags and
golden tags; do not convert an implicit host skip into a pass. See
[the Windows validation guide](platforms/windows.md) and
[the Linux validation guide](platforms/linux.md).

## Test repository

Functional, integration, destructive, and remote-history testing must use only:

```text
C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_GUI_Expand_Test_Repository
```

Its canonical `origin` is:

```text
git@github.com:CY68GI/Git_GUI_Expand_Test_Repository.git
```

Run the identity guard before a destructive test:

```powershell
dart run tool/test_repository_guard.dart
```

The guard must report `"isValid": true`. A copied checkout, alternate remote, symlink, wrong remote spelling, or the production repository is not an approved test target.

Under WSL, the same physical checkout is visible at
`/mnt/c/Data/ChatGPT_Files/ChatGPT_Codex_Files/Git_GUI_Expand_Test_Repository`.
That path may be inspected, but it does not inherit destructive-test or
remote-write permission for Linux execution. The current identity guard and
test pre-authorization are scoped to the exact Windows path and Windows
execution context. Run functional, integration, destructive, remote-history,
and Stash-deletion tests on Windows until a separate explicit test-boundary
change approves a native Linux test checkout.

Never use the production repository or its remotes as a destructive test
target.

## Git ownership in the Codex sandbox

The sandbox may run under a different Windows identity from the test repository owner. Never add an exception to global Git configuration. For the exact test repository, use process-scoped variables:

```powershell
$repo = 'C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_GUI_Expand_Test_Repository'
$env:GIT_CONFIG_COUNT = '1'
$env:GIT_CONFIG_KEY_0 = 'safe.directory'
$env:GIT_CONFIG_VALUE_0 = $repo
git -C $repo status
```

The Dart guard's `runTestRepositoryGit` helper provides the same process-scoped behavior.

## Remote-write consent

- Codex operations against the exact approved test repository and canonical test remote are pre-authorized, including pushes and destructive test operations.
- Every remote write for the production `Git_Gui_Expand` repository requires fresh explicit user consent. This includes pushes, remote ref/history changes, tags, and Release asset uploads.
- Consent does not carry to another repository, remote, branch/ref, force behavior, or later execution.
- Approval from an unrelated request is not remote-write consent.

Follow [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) immediately before every
production push, tag, remote-history change, or Release asset upload.

## Product invariants

- Every repository mutation enters the operation plan and is explicitly confirmed.
- Dangerous operations require fresh, operation-specific acknowledgement.
- Every supported Git capability must be discoverable and visually understandable.
- Use Git commands whenever Git supports the mutation. Direct filesystem behavior is limited to the documented exception registry.
- Keep settings, logs, updates, versions, and runtimes under the portable software root, never in a repository worktree or `.git` directory.

An invariant may be changed only through an explicit, scoped user request. Do not weaken one as an incidental implementation convenience.
