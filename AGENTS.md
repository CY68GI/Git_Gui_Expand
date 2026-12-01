# Git GUI Expand Agent Instructions

These rules are project invariants. Apply them to every task unless the user explicitly requests a scoped change to the named invariant.

## Test Repository Boundary

- Use only `C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_GUI_Expand_Test_Repository` for functional, integration, destructive, or remote-history testing.
- The canonical test remote is `git@github.com:CY68GI/Git_GUI_Expand_Test_Repository.git`.
- Before any test mutation, verify both the canonical repository path and its `origin` URL. If either differs, stop and report the mismatch.
- A copied checkout, alternate remote, symlink, redirected URL, or lookalike path does not inherit test privileges.
- Never use the production `Git_Gui_Expand` repository or its GitHub/Gitee remotes as a destructive test target.

## Remote-Write Consent

- Codex operations against the exact approved test repository and canonical test remote are pre-authorized, including test branches, pushes, remote-history clearing, Stash deletion, forced branch deletion, and `.git` metadata testing.
- Every remote write involving the production `Git_Gui_Expand` repository requires fresh explicit user consent in the current request or a later explicit confirmation. This includes pushes, remote ref/history changes, tags, and release-asset uploads.
- Approval is scoped to the named operation, repository, remotes, branches/refs, and force behavior. It cannot be inferred from an unrelated task, a standing preference, or an earlier execution.
- If target identity, remote, ref, force behavior, or release destination changes, stop and obtain new consent.
- Do not modify global Git configuration to bypass ownership checks. For the exact test repository, use process-scoped `GIT_CONFIG_COUNT`, `GIT_CONFIG_KEY_0=safe.directory`, and `GIT_CONFIG_VALUE_0=<exact test repository path>` or run under the owning user.

## Product Invariants

- Git operations must be visual-first: every supported capability needs a discoverable visible entry, understandable preview, unavailable reason, progress, and final outcome. Shortcuts, command IDs, and AI access are accelerators, not hidden primary interfaces.
- Every repository mutation must enter the operation plan, be explicitly confirmed, revalidate its preconditions, and report each result.
- Dangerous operations require operation-specific acknowledgement that is unchecked by default and cannot be reused or inherited.
- Repository changes use Git commands whenever Git supports the operation. Direct filesystem mutation is allowed only for documented exceptions such as Git-equivalent copy plumbing, `.git` metadata removal, OS integration, and portable application-data maintenance.
- Keep settings, logs, update packages, staging data, launcher state, versions, and managed Git runtimes outside repository worktrees and `.git` directories. Repository-local directories with those names are ordinary repository content.
- Preserve the application confirmation UI for every repository, including the test repository. Test pre-authorization applies to Codex-driven testing, not to a runtime confirmation bypass.

## Verification

- Destructive and integration tests must validate the test path and remote before mutation.
- Source changes require analyzer, relevant tests, and the project's full validation gate.
- Report every remaining exception or unresolved risk instead of silently weakening an invariant.
