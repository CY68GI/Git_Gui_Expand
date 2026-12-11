# Design

## Context

See `proposal.md` for motivation. The current Windows environment has Flutter 3.47.9, Visual Studio 2026 C++ tools, CMake/Ninja, Git, Node, OpenSpec, and a tag-only Windows release workflow. WSL Ubuntu 26.04 provides WSL2, systemd, WSLg, native Git/Python/fontconfig, 16 CPUs, and a large ext4 filesystem, but lacks Flutter Linux, GTK development headers, CMake/Ninja/clang/pkg-config, `unzip`, and native Node/OpenSpec.

The Windows Flutter SDK contains only Windows and Android engine artifacts; using it from WSL does not provide a Linux build. Conversely, a Linux Flutter SDK cannot produce a supported Windows desktop binary. The current tests also contain unguarded Windows packaging checks and platform-specific golden images.

## Goals / Non-Goals

**Goals:**

- Make Linux the normal source-editing, shared-test, OpenSpec, and Linux-build environment.
- Preserve native-host builds: Linux Flutter SDK on Linux and Windows Flutter SDK/Visual Studio on Windows.
- Establish automated Linux and Windows validation while keeping release publication tag-only and Windows-hosted.
- Make platform-specific tests explicit instead of relying on silent runtime skips.
- Make WSL/Linux setup reproducible and avoid sharing generated caches with Windows.

**Non-Goals:**

- Implementing Linux-specific runtime features such as folder selection, file-manager integration, desktop shortcuts, update installation, Launcher, or packaging.
- Cross-compiling Windows binaries on Linux or using Wine as a supported build path.
- Publishing Linux release packages or changing the existing Windows/Gitee release retention policy.
- Changing application storage, operation planning, Git command semantics, or user-facing behavior.
- Replacing the current canonical test repository boundary; native Linux will require a separately approved boundary change.

## Decisions

### Use an ext4 Linux workspace, not `/mnt/c`, as the primary build checkout

The Linux checkout will live under the WSL filesystem, such as `~/src/Git_Gui_Expand`. Git remains the synchronization mechanism with the Windows checkout. Windows-mounted `/mnt/c` remains useful for reading the canonical test repository at its existing path, but Flutter builds, `.dart_tool`, and `build` stay on ext4.

This avoids v9fs I/O and file-watch overhead and prevents Windows absolute package URIs from leaking into Linux builds. A shared checkout was rejected because Flutter/Pub generate host-specific caches and build graphs.

### Build each desktop target on its native host

Linux CI and local WSL use a Linux Flutter SDK to run `flutter build linux`. Windows CI or a Windows VM uses the Windows Flutter SDK and Visual Studio to run `flutter build windows`.

Cross-compilation, Wine, and invoking Windows `.exe` build tools from WSL were rejected because they are unsupported, difficult to reproduce, and do not exercise the same packaging and runtime behavior as a Windows host.

### Separate development CI from tag-only release publication

The existing `windows-release.yml` remains responsible for `v*` tags, PortableGit, Windows packaging, GitHub/Gitee publication, and retention pruning. New non-publishing workflows validate ordinary pushes and pull requests:

- Linux CI installs pinned apt dependencies and Linux Flutter, validates localization, runs shared/Linux tests, analyzes, and builds a Linux artifact.
- Windows CI runs shared/Windows tests, analyzes, and performs a Windows build smoke check without publishing a Release.

Combining publication into the pull-request workflow was rejected because verification must not require or accidentally trigger remote Release writes.

### Partition tests and goldens explicitly by platform

Use test tags or equivalent platform groups for shared, Windows-only, Linux-only, and platform-golden suites. Existing PowerShell, PortableGit packaging, Launcher, shortcut, and Windows integration checks are tagged Windows-only rather than silently returning on Linux. Linux CI runs shared plus Linux-tagged tests; Windows CI runs shared plus Windows-tagged tests.

Existing Windows golden images remain Windows-golden assets. Linux golden baselines, if needed, live in a separate platform path or tag and are never compared against Windows rasterization.

### Pin the Linux toolchain in one verifiable bootstrap path

Provide a Linux development bootstrap/check script and documentation that pin the same Flutter/Dart version as Windows, declare required apt packages, configure a Linux-only pub cache/worktree, and install native Node/npm/OpenSpec for Linux workflows. The bootstrap must be idempotent and report versions rather than silently upgrading tools.

This creates a repeatable local and CI setup. Manually documenting packages without an executable check was rejected because missing GTK, CMake, or compiler packages otherwise fail late in the build.

### Keep Windows interactive acceptance mandatory

Automated Windows CI covers compilation, shared tests, Windows-only tests, and packaging. A Windows VM or physical Windows machine is still required before release for interactive checks: native folder picker, file reveal/default-app opening, desktop shortcut, Launcher restart/rollback, PortableGit activation, update flow, and file-manager integration.

The acceptance matrix will be documented and recorded in the release checklist. Relying only on Linux unit tests or WSLg was rejected because those surfaces do not exercise Windows shell integration.

### Preserve test-repository and operation-safety boundaries

WSL accesses the existing canonical test repository through its Windows-mounted path. Native Linux testing later needs an explicit OpenSpec decision defining a native test path and remote identity. Git operation plans, dangerous confirmations, and production remote-write approval remain unchanged.

## Risks / Trade-offs

- **Linux and Windows Flutter engines render differently** -> Maintain platform-specific golden tags/assets and keep shared layout assertions platform-neutral.
- **Missing Linux packages cause late build failures** -> Bootstrap and CI run an environment verification step before dependency resolution/build.
- **Windows-only regressions can hide behind green Linux CI** -> Make Windows CI required for changes and retain the Windows VM acceptance checklist before tags.
- **Linux CI increases build cost** -> Cache Flutter/Pub, run Linux builds on relevant source changes, and keep release packaging in the tag workflow.
- **WSL remains slower than native Linux for GUI and desktop integration** -> Use WSL for Linux build/unit coverage and native Linux/CI for final Linux desktop validation when that work begins.
- **Native Node/OpenSpec is absent in the current WSL image** -> Bootstrap installs Linux-native Node/npm/OpenSpec; invoking Windows Node shims from WSL is unsupported.
- **The current Windows test repository path is not portable to a native Linux machine** -> Keep WSL work on the same physical path and create a separate approved test-boundary change before native Linux integration tests.
- **Developers may accidentally share `build` or `.dart_tool`** -> Document separate worktrees/caches and add environment-check warnings for Windows paths in Linux package configuration.

## Migration Plan

1. Add test tags/groups and platform golden layout, then verify the existing Windows suite still runs unchanged.
2. Add Linux bootstrap/environment verification and Windows CI validation workflows without changing release publication.
3. Add Linux CI and its build artifact, initially verify it as a non-release workflow.
4. Move local primary development to the ext4 Linux checkout; keep the Windows checkout for Windows verification and optional local builds.
5. Update developer, platform, architecture, contribution, and release-check documentation.
6. If needed, roll back the migration by removing the new validation/bootstrap files and continuing to use the existing Windows workflow; no application data migration is involved.
