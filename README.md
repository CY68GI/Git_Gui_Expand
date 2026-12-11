# Git GUI Expand

<img src="assets/icons/app_icon.png" alt="Git GUI Expand icon" width="96">

English | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md)

[![Linux CI](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/linux-ci.yml/badge.svg)](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/linux-ci.yml)
[![Linux Release](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/linux-release.yml/badge.svg)](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/linux-release.yml)
[![Windows CI](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/windows-ci.yml)
[![Windows Release](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/windows-release.yml/badge.svg)](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/windows-release.yml)
![platform](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011%20%7C%20Linux%20amd64-0078D4)
![license](https://img.shields.io/badge/license-MIT-blue)

## Screenshots

| Main page | Operation plan |
| --- | --- |
| <img src="docs/images/start-page.png" width="480" alt="Main page"> | <img src="docs/images/operation-plan.png" width="480" alt="Operation plan"> |

| Remote management | Appearance settings |
| --- | --- |
| <img src="docs/images/remote-management.png" width="480" alt="Remote management"> | <img src="docs/images/appearance-settings.png" width="480" alt="Appearance settings"> |

Git GUI Expand is a Flutter desktop application for working with an existing Git
repository through a dual-pane file workspace. Windows 10/11 and Debian/Ubuntu
AMD64 are released runtime targets. Shared development is Linux-primary, while
each native package is built and accepted on its own host. File and history
changes run through the local Git CLI; the application is a visual layer over
Git rather than a replacement implementation.

Current version: `0.13.1`

- GitHub: <https://github.com/CY68GI/Git_Gui_Expand>
- Gitee: <https://gitee.com/CY68EWZRY/Git_Gui_Expand>

## Features

- Open a repository with the native system directory chooser on Windows or Linux.
- Open an empty folder and optionally run `git init` immediately.
- Clone a repository from HTTPS, SSH, or a local Git URL.
- Clear `.git` metadata only for repositories without any configured remote;
  working files are preserved and the destructive consequences are explained.
- Reopen verified Git repositories from the recent-repository list.
- Browse the same repository in independent left and right panes.
- Select files and folders with checkboxes and perform batch operations.
- Cut, copy, paste, rename, move, and delete through Git commands.
- Review every repository mutation in a pending operation plan before execution.
- Revalidate repository, path, and remote state before execution; stale plans stop
  with a localized drift summary and recovery action.
- Stage, unstage, commit, push, manage multiple remotes, and create, switch,
  rename, or delete local branches.
- Validate effective Git author/committer identity before commit planning and
  again before staging or commit creation.
- Inspect upstream ahead/behind state and fetch the current upstream or all
  remotes through the operation plan.
- Safely Pull only clean, non-diverged branches through fetch followed by
  `git merge --ff-only`; no automatic merge commit is created.
- Create, list, apply, pop, and drop Git stashes.
- Manage GitHub, Gitee, GitLab, Bitbucket, and generic Git remotes.
- Clear a selected remote history with an atomic empty-root commit after an
  explicit project/branch confirmation.
- Open a selected file in File Explorer or with its default application.
- Show project size, file size, branch, status, and pending changes.
- Switch between IEC/SI size units and byte/bit base units.
- Use light, dark, or operating-system display mode with Emerald, Ocean,
  Violet, Amber, and Rose color schemes.
- Keep the three bundled UI fonts visible and choose installed system fonts from
  one searchable picker; use a safe 90%–100%–110% text scale.
- Use English, Simplified Chinese, or Traditional Chinese, or follow the
  operating-system language.
- Record normal and detailed logs in the selected interface language.
- Create a desktop shortcut from **Settings → About**.
- Show the actual executable versions of `git_gui_expand` and
  `GitGuiExpandLauncher` in **Settings → About**.
- Scan and one-click clean old versions and downloaded installers from
  **Settings → About**.
- Use automatic updates through a stable Launcher and isolated version
  directories, with startup health checks and rollback.
- Keep only the current version after a successful update and remove downloaded
  update packages and staging files.

The system-font entry opens a dedicated picker with search pinned above the
installed-font list. Font enumeration starts only when the picker is first
opened and is reused for later opens in the same Settings session. Choosing a
font updates the draft and preview immediately; closing the picker leaves the
draft unchanged, and **Save settings** applies the final choice. A compact
overflow cue appears only when the font page itself requires scrolling.

## Git feature coverage

Legend: `✅` implemented in the application, `❌` not currently implemented.

| Git capability | Status | Notes |
| --- | --- | --- |
| Open an existing initialized repository | ✅ | Native Windows picker and recent-repository history |
| `git init` | ✅ | One-step preview, target revalidation, explicit confirmation |
| `git clone` | ✅ | Preview dialog, destination revalidation, explicit confirmation |
| Remove Git metadata (`.git`) | ✅ | Exclusive planned step; only when no remote is configured; working files remain |
| `git status` | ✅ | Branch, staged, unstaged, and untracked state |
| List tracked and untracked files | ✅ | `.gitignore`-aware enumeration |
| Selective staging / hunk staging | ❌ | Staging is currently all-or-nothing |
| `git add -A` / stage all | ✅ | Planned and confirmed before execution |
| Unstage all | ✅ | Keeps workspace file contents |
| `git commit` / commit all changes | ✅ | Commit message and confirmation required |
| Amend, sign-off, GPG-signed commits | ❌ | Not implemented |
| Diff viewer | ✅ | Read-only comparison of working tree, index, and `HEAD` changes |
| Hunk editor | ❌ | Hunk selection and editing are not implemented |
| `git mv` / rename and move | ✅ | Files and folders |
| Copy through Git objects and index | ✅ | Git has no native `git cp` |
| `git rm` / `git clean` deletion | ✅ | Dangerous confirmation required |
| Display current branch | ✅ | Shown in the commit workspace |
| Create, switch, rename, delete branches | ✅ | Planned locally before execution |
| Merge, rebase, cherry-pick | ❌ | Not implemented |
| Reset, revert, restore UI | ❌ | Internal reset is used only by remote-history clearing |
| `git stash` | ✅ | Create, apply, pop, drop, and include untracked files |
| Create, delete, or push tags | ❌ | Release tags are managed outside the UI |
| Git log, graph, blame, reflog | ❌ | Application logs are not Git history |
| Git grep / bisect | ❌ | Not implemented |
| Merge conflict editor | ❌ | Not implemented |
| List/add/edit/remove remotes | ✅ | Multiple platform remotes |
| Push current branch | ✅ | One or all remotes; upstream is configured |
| Fetch | ✅ | Upstream/all-remote fetch is planned; successful remote-tracking refs are retained on partial failure |
| Pull | ✅ | Clean tracked branches only; fetch then `git merge --ff-only`; diverged histories are rejected |
| Clear remote history | ✅ | Ref snapshot revalidation, atomic per-ref leases, empty-root replacement, and retained backups |
| SSH/HTTPS authentication | ✅ | Delegated to the installed Git credential system |
| Submodules, worktrees, sparse checkout | ❌ | Not implemented |
| Git LFS | ❌ | Not implemented |
| Hooks editor | ❌ | Not implemented |
| Archive / bundle / fsck / gc UI | ❌ | Not implemented |

## Read-only change review

Open **Review** in the commit workspace, or click a changed file, to inspect
unified diffs for working-tree, staged, and combined `HEAD` changes. The review
shows the Working Tree -> Index -> Local Branch -> Remote state chain, file
status badges, old/new line numbers, and explicit binary or oversized-change
messages. The panel can be resized on wide windows and opens as a full-screen
surface when space is constrained.

This increment is read-only. It does not stage, unstage, discard, or commit
changes. File-level staging, hunk staging, commit options, history, recovery,
branch management, and conflict workflows remain separate incremental changes.

## Requirements

To run a published package:

- Windows 10 or Windows 11 x64, or a Debian/Ubuntu AMD64 system.
- Git 2.40 or newer. Linux DEB installation declares Git as a dependency;
  the Windows PortableGit package can provide it automatically.

For source development:

- Linux development uses Ubuntu 26.04 on an ext4 workspace with Flutter 3.47.9,
  Dart 3.13.7, Linux Git, GTK3, and the pinned toolchain from
  [Development Environments](docs/DEVELOPMENT_ENVIRONMENTS.md).
- Windows development uses Flutter 3.47.9, Dart 3.13.7, Git 2.40 or newer, and
  Visual Studio with the **Desktop development with C++** workload.
- Linux and Windows checkouts keep separate generated directories and caches.

Linux is distributed as an AMD64 Debian package. macOS remains deferred.

## Build and test

Each native target is built on its own host. Flutter cannot cross-compile the
Windows runner from Linux.

Linux-primary validation:

```bash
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
bash tool/package_linux_deb.sh --tag v0.13.1
```

The Linux DEB is written to `dist/git-gui-expand_0.13.1-1_amd64.deb` and can be
installed with `sudo apt install ./git-gui-expand_0.13.1-1_amd64.deb`.

Native Windows validation:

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

The Flutter build output is:

```text
build\windows\x64\runner\Release\
```

Create the distributable ZIP with:

```powershell
.\tool\package_windows_release.ps1 -Tag v0.13.1
```

Ordinary pushes and pull requests run read-only Linux and Windows validation
workflows. Both must pass before release evidence is complete. Windows CI or a
Windows VM is the fallback for native Windows builds; a green Linux job never
waives Windows validation or the interactive Windows acceptance checklist. Wine,
Windows cross-compilation from Linux, and production release publication from
WSL are unsupported.

## Downloads

Download releases from [GitHub Releases](https://github.com/CY68GI/Git_Gui_Expand/releases)
or [Gitee Releases](https://gitee.com/CY68EWZRY/Git_Gui_Expand/releases).

1. `Git_Gui_Expand-<tag>-windows-x64.zip` is the recommended standard package.
   Install Git for Windows from <https://git-scm.com/download/win>; the app
   always prefers a valid system Git.
2. `Git_Gui_Expand-<tag>-windows-x64-PortableGit.zip` includes the pinned
   PortableGit runtime and is intended for computers where Git cannot be
   installed separately.
3. `PortableGit-<version>-64-bit-runtime.zip` is the independent runtime update
   package.
4. `git-gui-expand_<version>-1_amd64.deb` is the Debian/Ubuntu AMD64 installer.

GitHub publishes the Windows packages and Linux DEB. To stay within Gitee's
repository-wide attachment quota, Gitee retains the current and previous
standard Windows package and Linux DEB. Download PortableGit and runtime
packages from GitHub.

The standard package is recommended because it lets Windows and the user keep
Git, SSH, and credential-manager updates under their normal maintenance.
The PortableGit package can optionally add its stable
`runtime/git/current/cmd` directory to the current-user or system `PATH` from
Settings → Git. It backs up PATH before every change and can remove only the
managed entry.

## Release layout

```text
Git GUI Expand/
  GitGuiExpandLauncher.exe
  current-version.txt
  versions/
    0.13.1/
      maintenance/
        GitGuiExpandLauncher.exe
      git_gui_expand.exe
      flutter_windows.dll
      data/
      version.json
  userdata/
    settings.json
    recent_repositories.json
    logs/
      normal-YYYY-MM-DD.log
      detailed-YYYY-MM-DD.log
    updates/
      launcher.log
```

Always start the distributed application with `GitGuiExpandLauncher.exe`.
The Launcher validates the version marker and payload, repairs a missing current
version from a valid `versions/<version>` directory, and also supports a flat
development/release directory containing `git_gui_expand.exe` beside `data`.

Windows portable packages keep application data under the software directory in
`userdata`. The installed Linux DEB stores settings and logs under
`${XDG_DATA_HOME:-$HOME/.local/share}/git_gui_expand/userdata`.
The software directory must be writable; extracting under `Program Files` may
require additional permissions.

## Operation safety

File moves, copies, renames, deletes, commits, pushes, remote changes, and remote
history clearing are first added to the operation plan. Repository, branch,
HEAD, status, affected paths, bootstrap destinations, and remote refs are
revalidated before mutation. Nothing is executed until the plan is confirmed;
dangerous steps require explicit confirmation;
remote history clearing additionally requires
`remote-owner/project/branch` to be typed exactly.

Every supported Git capability has a visible entry, preview, unavailable reason,
progress, and outcome; shortcuts and command identifiers are accelerators rather
than hidden alternatives. Repository mutations use Git commands or plumbing.
Direct filesystem behavior is limited to Git-equivalent copy, eligible `.git`
removal, OS integration, and portable application-data maintenance.

Git commands are executed without shell string concatenation. Protected
branches, authentication failures, network failures, and servers that do not
support atomic push are reported as failures rather than being treated as
successful operations. Remote clearing refreshes every ref hash and uses atomic
per-ref leases so changed known refs abort before target replacement.

## Updates

The update page supports both GitHub and Gitee as release sources. Choose Gitee
for networks in mainland China. New releases do not publish separate `.sha256`
assets; the updater reads SHA-256 from the GitHub release asset metadata. When
the package bytes are downloaded from the Gitee mirror, the same GitHub tag and
asset name provide the expected digest. If no trusted digest is available,
automatic installation is disabled and the release page remains available.

The Launcher downloads and verifies a Windows x64 ZIP, extracts the new version
to `versions/<version>`, and switches versions after the running application
exits. A new version that does not stay alive for the startup health check is
rolled back automatically.

After a successful update, only the current version is retained. All older
version directories, downloaded update ZIPs, partial downloads, and staged
extraction folders are removed. Settings, logs, recent repositories, and other
`userdata` files are shared across versions.

The app also performs the same cleanup during startup. This is required because
older Launcher versions cannot update themselves. The payload includes a
maintenance Launcher; after the running app exits, a maintenance helper retries
copying it over the root `GitGuiExpandLauncher.exe` once Windows releases the
running executable.

Release notes are generated from the previous Git tag to the current tag and are
provided in English, Simplified Chinese, and Traditional Chinese.

## Documentation

- [User guide](docs/USER_GUIDE.md)
- [简体中文使用指南](docs/USER_GUIDE.zh-CN.md)
- [繁體中文使用指南](docs/USER_GUIDE.zh-TW.md)
- [Development environments](docs/DEVELOPMENT_ENVIRONMENTS.md)
- [Platform guides](docs/platforms/README.md)
- [Windows acceptance checklist](docs/WINDOWS_ACCEPTANCE_CHECKLIST.md)
- [Linux DEB acceptance checklist](docs/LINUX_DEB_ACCEPTANCE_CHECKLIST.md)
- [Contributing and safety](docs/CONTRIBUTING.md)
- [Release checklist](docs/RELEASE_CHECKLIST.md)
- [Architecture](docs/ARCHITECTURE.md)
- [PortableGit notices](docs/PORTABLEGIT.md)
- [Interaction design](docs/UX.md)

## Acknowledgements

Thanks to DeepSeek and ChatGPT Codex for their collaboration across ideation,
implementation, testing, documentation, and ongoing iteration. Thanks to
OpenSpec for providing a structured workflow for requirement exploration,
change planning, specification synchronization, task review, and archival.

## License

This project is licensed under the [MIT License](LICENSE).
