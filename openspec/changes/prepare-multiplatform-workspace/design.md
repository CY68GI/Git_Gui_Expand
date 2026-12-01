# Design

## Context

See `proposal.md` for motivation. The current checkout uses Flutter's standard platform layout, but generated content dominates the workspace: `build/` is approximately 1.9 GiB, `dist/` approximately 1.3 GiB, and `.dart_tool/` approximately 280 MiB. `dist/` mixes current and historical Windows release packages, split Gitee assets, and locally rebuilt files that are not the published GitHub bytes.

The repository already has useful platform-specific boundaries in the Flutter-managed `windows/`, `linux/`, and `macos/` directories. The Dart application is feature-first and remains mostly platform-neutral, although several services contain Windows-only implementations that will need a later platform-adapter change. The local `main` branch is one commit ahead of both configured remotes; this workspace maintenance must not rewrite or discard that commit.

## Goals / Non-Goals

**Goals:**

- Keep one local offline copy of the current standard release, current PortableGit application package, and matching independent runtime package.
- Remove historical and regenerable artifacts without touching tracked source or the current Git branch history.
- Make platform documentation and historical test material easy to locate before Linux development starts.
- Preserve Flutter's canonical top-level platform directories and document future platform-code boundaries.

**Non-Goals:**

- Adding Linux or macOS runtime code, dependencies, workflows, launchers, installers, or platform adapters.
- Replacing the existing PowerShell folder picker or Windows update/PortableGit architecture.
- Moving `windows/`, `linux/`, or `macos/` beneath another directory.
- Reorganizing `lib/features`, `lib/core/services`, the test tree, or `tool/` in this change.
- Deleting tracked documentation solely for size reduction.

## Decisions

### Retain current release binaries outside `dist/`

Create an ignored local directory:

```text
release-archive/
  v0.12.0/
    Git_Gui_Expand-v0.12.0-windows-x64.zip
    Git_Gui_Expand-v0.12.0-windows-x64-PortableGit.zip
    PortableGit-2.56.1-64-bit-runtime.zip
    SHA256SUMS.local.txt
```

Prefer the byte-identical GitHub Release assets. If the GitHub PortableGit or runtime download remains unavailable, retain the complete local build and record its local-build provenance and SHA-256 in `SHA256SUMS.local.txt`. The local archive is backup data and must be ignored by Git.

Alternative considered: keep binaries in `dist/`. Rejected because `dist/` is a generated release output and the old/current packages would become mixed again.

### Treat build and distribution directories as disposable

After archive verification, remove `dist/` and regenerate local tool state with `flutter clean`, `flutter pub get`, and `flutter gen-l10n`. This also removes release staging, PortableGit download caches, test caches, debug builds, and stale Flutter ephemeral directories.

Alternative considered: delete only selected old files. Rejected because many caches are reproducible and selective cleanup leaves ambiguity about which files are still needed.

### Preserve the Flutter platform layout

Keep `windows/`, `linux/`, and `macos/` at repository root. Future platform-specific Dart integration points will be documented under a proposed `lib/core/platform/{windows,linux,macos}/` structure and created only when Linux implementation starts.

Alternative considered: create a `platforms/` wrapper. Rejected because Flutter tooling and native build files expect root-level platform directories.

### Split platform guidance by operating system

Replace the single roadmap entry point with:

```text
docs/platforms/README.md
docs/platforms/windows.md
docs/platforms/linux.md
docs/platforms/macos.md
```

The index links the existing platform notes and clearly marks Windows as active, Linux as next, and macOS as retained but deferred.

Alternative considered: leave all notes in `docs/PLATFORM_ROADMAP.md`. Rejected because Linux build, packaging, and adapter requirements will grow quickly and should not mix with Windows release procedures.

### Archive obsolete test material rather than delete it

Move the unreferenced `docs/TEST_REPORT_0.9.7.md`, `docs/TEST_REPORT_0.9.8.md`, `docs/TEST_REPORT_0.9.9.md`, and `docs/test-repository/README.md` into `docs/archive/test-reports/`.

Alternative considered: delete them. Rejected for this cleanup because they are small and may retain historical testing context; moving them reduces top-level clutter while preserving access.

### Ignore generated local-only files

Add ignore rules for `/release-archive/`, `/RELEASE_NOTES.md`, and `/test/failures/`. These are local/generated outputs and should not appear as unstaged content after release or failed golden tests.

## Risks / Trade-offs

- **The locally built PortableGit package may not match GitHub's published SHA-256** → Prefer downloading GitHub assets; otherwise record local-build provenance in the local checksum manifest and rely on GitHub as the authoritative public copy.
- **Removing `build/` and `.dart_tool/` slows the first subsequent build** → Regenerate with documented Flutter commands and run the full validation gate after implementation.
- **The permission-restricted `build/opencc-tool` subtree may resist ordinary cleanup** → Verify the exact resolved path and use the narrowest elevated deletion only if standard `flutter clean` cannot remove it.
- **Documentation links can break during platform-doc splitting** → Search all references and update README links in the same task.
- **The local branch is already one commit ahead of both remotes** → Do not reset, rewrite, or otherwise alter history; cleanup is staged and committed as an ordinary follow-up only after separate implementation approval.
- **Local release archive deletion would be irreversible after old online assets are replaced** → Verify all three retained archives and hashes before deleting any local historical packages.

## Migration Plan

1. Verify current release assets and hashes.
2. Create and verify the ignored local release archive.
3. Split and link platform documentation; archive historical reports.
4. Update ignore rules and documentation references.
5. Run `flutter clean` and remove remaining generated release/build directories.
6. Restore generated development dependencies, run analyzer/tests/localization checks, and verify the repository remains clean apart from the intended plan changes.

Rollback is straightforward because all removed build/dist content is reproducible, tracked documentation remains recoverable through Git, and public releases remain available on GitHub. The local release archive must not be removed until its replacement source is verified.
