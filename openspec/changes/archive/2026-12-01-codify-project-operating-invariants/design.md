# Design

## Context

The project already has detailed operation-safety, sync, review, runtime, localization, and guide specifications, but cross-cutting rules are spread across workflows and agent behavior. The approved test repository exists and its local `.git/config` currently names `Git_Gui_Expand_Test_Repository` with different capitalization from the canonical `Git_GUI_Expand_Test_Repository` target. The Codex sandbox also runs as a different Windows identity from the test repository owner, so Git rejects direct inspection with `dubious ownership`.

See `proposal.md` for motivation and the delta specifications for observable requirements.

## Goals / Non-Goals

**Goals:**

- Separate durable product behavior from agent and development-process rules while applying both consistently.
- Make the test repository, remote-write consent, visual-first presentation, Git-native mutation, portable data, operation-plan, and danger-confirmation invariants enforceable.
- Provide a small exception registry rather than allowing ad hoc filesystem substitutions.
- Make violations fail in automated tests or policy checks before release.

**Non-Goals:**

- Adding new Git capabilities or redesigning existing screens.
- Replacing the current operation-plan architecture or updater.
- Modifying the test repository or production remote during planning.
- Storing credentials or expanding Git authentication behavior.

## Decisions

### Use AGENTS.md for agent workflow and specifications for product behavior

The root `AGENTS.md` will own development-time rules: the only destructive/integration test repository and remote, process-scoped ownership handling, pre-authorized Codex operations against that exact test pair, and fresh user consent before Codex performs remote writes for the production source repository. OpenSpec capabilities will own user-visible and system-observable behavior.

This avoids encoding Codex-specific instructions as runtime requirements while still requiring both layers in the same implementation change. A direct user request to modify an invariant must name the affected rule and scope; convenience, urgency, or an unrelated request cannot override it.

Alternative considered: placing every rule in one meta-spec. That would mix tool policy with product behavior and make future runtime and agent changes harder to validate.

### Treat one displayed execution plan as one consent unit

Remote consent is scoped to a concrete pending plan. Before execution, the plan must show every destination remote, project/URL, branch or ref, operation type, and force/history effect. One approval may cover all remote writes visibly listed in that plan, but the approval expires after that execution attempt and cannot be reused.

For Codex work, operations against the exact approved test repository and canonical test remote are pre-authorized by the project invariant, including destructive and remote-write tests. Any other repository is protected: a current user request to push or upload a release is explicit consent only for that named production operation, while a later push or asset upload requires a new request. A general optimization or cleanup instruction never implies remote-write consent.

The pre-authorization MUST fail closed. A copied checkout, alternate remote, redirected URL, case-insensitive alias that cannot be canonicalized, or path outside the approved test root does not inherit the exemption. The application's own operation-plan and danger confirmations remain unchanged for every repository, including the test repository; the exemption applies only to Codex-driven testing and release-development actions governed by `AGENTS.md`.

Any route, remote, ref, or force-state change invalidates the preview and consumes the old approval.

### Use exact test targets and process-scoped ownership handling

The only permitted functional/destructive test targets are the fixed local test repository and canonical test remote. Tests must verify both identity and target before mutation. The canonical remote spelling is `Git_GUI`, so implementation should align the local `origin` URL if the case-sensitive policy check finds a mismatch.

When Git reports dubious ownership, automation must use process-scoped `GIT_CONFIG_COUNT`, `GIT_CONFIG_KEY_0`, and `GIT_CONFIG_VALUE_0` values limited to the exact test repository path, or run under the owning user. It must not modify global Git configuration or add broad parent-directory exceptions.

### Represent visual completeness as command metadata and tests

The shared command registry will gain metadata describing a visible entry point, preview surface, unavailable-reason surface, progress/result surface, and test identifiers. A capability is not considered complete when only its command callback or technical Git path exists.

Read-only operations may execute after a visible loading action but do not require the mutation plan. Mutating operations continue through the existing plan and confirmation workflow. Shortcut, toolbar, menu, and future command-palette entries resolve to the same command identity.

### Maintain a central Git-native exception registry

Repository mutations use Git whenever a supported command exists. A central, reviewed exception registry will enumerate the few allowed misses and their constraints:

- Git-equivalent copy using Git index/plumbing behavior because Git has no native `cp`;
- `.git` metadata removal after its dedicated eligibility and danger workflow;
- clipboard, file picker, Explorer, and default-application integrations that do not mutate repository content;
- portable application-data, updater, launcher, logging, and managed-runtime maintenance outside repository roots.

Static tests will reject direct repository filesystem mutations in Git-capable service paths unless the path is explicitly allowlisted and logged.

### Enforce portable boundaries at every resolved path

Software-owned roots continue to derive from the installation root. A path guard will canonicalize and verify maintenance, update, runtime, version, and logging targets before access. It will reject paths that escape the software boundary, resolve inside an opened repository, or exploit repository-local lookalike directories.

The UI will expose the resolved software and managed-runtime paths so permission and portability failures are diagnosable without writing fallback data into a repository.

### Preserve and strengthen danger acknowledgement

The existing operation plan remains the sole execution authority. Dangerous steps gain stable hazard identifiers and fresh acknowledgement state. Accepting one hazard, reopening a preview, adding or removing a step, or changing a target must clear prior acknowledgement. History-replacing operations continue to require the strongest confirmation supported by their preview, including exact project/branch text where applicable.

### Validate invariants at three levels

1. Policy checks validate `AGENTS.md` and the canonical test repository/remote.
2. Unit and integration tests validate operation plans, consent, hazard state, Git command selection, path boundaries, and visible command availability.
3. Windows smoke tests verify representative file, remote, progress, failure, and danger workflows against the test repository only.

## Risks / Trade-offs

- **Strict remote consent can feel repetitive** -> Scope consent to a fully described execution plan rather than each individual command, while prohibiting reuse.
- **The test-repository exemption can spill into production** -> Validate both canonical path and remote, resolve aliases before use, and fail closed whenever identity is uncertain.
- **GitHub remote names are generally case-insensitive, so casing drift may stay hidden** -> Compare canonical remote identity in tests and normalize the configured test URL.
- **Filesystem exceptions are unavoidable** -> Keep a small reviewed registry, require logging, and fail static checks for unregistered repository mutations.
- **Path guards can reject valid junctions or symlinked installations** -> Resolve canonical paths and test supported deployment layouts explicitly rather than weakening the boundary globally.
- **Visual completeness metadata can drift from the actual UI** -> Resolve metadata from the same command registry used by controls and test the rendered entry point.
- **Danger acknowledgement can be accidentally reused across plan edits** -> Bind acknowledgement to a plan revision and hazard identity, then clear it on any relevant change.
- **AGENTS.md can be ignored by non-Codex contributors** -> Mirror operational expectations in contributor documentation and automated checks where possible.

## Migration Plan

Add the policy and specifications first, then introduce path/hazard metadata and validation without changing existing operation ordering. Align the test remote spelling and process-scoped ownership configuration, add static and behavioral tests, and update contributor/user documentation. No repository data or portable user data requires migration. Rollback consists of reverting policy metadata and validators while retaining the existing safety execution path.

## Open Questions

None.
