# Contributing Safely

The root [`AGENTS.md`](../AGENTS.md) contains the binding project invariants. This document summarizes the development workflow; if the two differ, `AGENTS.md` controls.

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
