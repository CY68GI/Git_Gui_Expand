# Proposal

## Why

The project now has enough Git, safety, runtime, and localization behavior that cross-cutting working rules can drift between features, tests, and agent-assisted changes. The project needs durable invariants that make the approved test environment and its Codex pre-authorization, human consent for production remote writes, visual-first Git interaction, portable data separation, operation planning, Git-native execution, and danger acknowledgement explicit and enforceable.

## What Changes

- Add a root `AGENTS.md` policy that applies to all future Codex work unless the user explicitly requests a scoped change to that policy.
- Restrict destructive and integration testing to `C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_Gui_Expand_Test_Repository` and its canonical test remote `git@github.com:CY68GI/Git_GUI_Expand_Test_Repository.git`.
- Pre-authorize Codex test operations, including remote and destructive operations, only when both the canonical test repository and canonical test remote match exactly.
- Require fresh user consent before every remote-write request targeting the production source repository, including pushes and release-asset uploads; the test-repository pre-authorization MUST NOT extend to another repository, remote, or copied checkout.
- Define a visual-first Git interaction contract: every Git capability must have a visible entry point, understandable effect preview, disabled reason, execution progress, and final result. Keyboard and command-palette access remain accelerators, not the only interface.
- Define the portable data boundary: settings, logs, updates, staged downloads, launcher state, and version/runtime directories remain outside repository worktrees and `.git` metadata.
- Preserve the existing mandatory operation-plan, precondition revalidation, and explicit danger-confirmation model for all mutating repository operations.
- Define Git-native execution and an explicit exception registry for capabilities Git does not provide, such as `git cp`, `.git` metadata deletion, and operating-system or application-data integration.
- Add automated and documentation checks for test-target identity, remote-write consent, visual completeness, portable path separation, Git-command use, and danger acknowledgement.

## Capabilities

### New Capabilities

- `visual-git-operation-contract`: Defines visual-first discoverability and feedback for Git operations, Git-native mutation boundaries, and the allowed exception registry.
- `portable-data-boundary`: Defines which state belongs to the portable software installation and prohibits application data from leaking into repository worktrees or `.git` metadata.

### Modified Capabilities

- `repository-operation-safety`: Adds fresh application-side remote-write consent and operation-specific acknowledgement requirements without weakening the existing preview, revalidation, single-use confirmation, or audit behavior. Codex's test-repository exemption remains an agent-policy rule rather than a runtime bypass.

## Impact

Affects root agent instructions, OpenSpec capability specifications, operation-plan dialogs, remote push and release workflows, visual interaction tests, filesystem boundary tests, documentation, and test fixtures. Existing Git behavior and confirmation safety are preserved; no repository content is migrated by this planning change.
