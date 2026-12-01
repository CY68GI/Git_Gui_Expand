# repository-operation-safety Specification

## Purpose

Provides a consistent safety contract for previewing, confirming, validating,
and auditing every Git operation that can change a repository or its remote
history.

## Requirements

### Requirement: All mutating operations have a preview

The system SHALL present a user-visible preview before executing any operation
that can change worktree files, Git metadata, refs, remotes, branches, Stashes,
history, or a repository-creation destination.

#### Scenario: Queue an opened-repository mutation

- **WHEN** the user requests a file, commit, push, branch, Stash, remote, or
  remote-history mutation
- **THEN** the system shows the planned effect and makes no repository change
  until the user confirms execution

#### Scenario: Preview a repository bootstrap action

- **WHEN** the user requests `git init`, `git clone`, or `.git` metadata removal
- **THEN** the system shows the target path and resulting repository lifecycle
  change before execution

### Requirement: Confirmation is explicit and single-use

The system MUST require explicit confirmation for every previewed operation and
MUST NOT execute a confirmed operation more than once.

#### Scenario: Cancel a preview

- **WHEN** the user cancels a preview or closes the confirmation without
  approving it
- **THEN** the system leaves the repository and destination unchanged

#### Scenario: Confirm a preview

- **WHEN** the user approves a valid preview
- **THEN** the system executes that preview once and reports the final outcome

### Requirement: Execution preconditions are revalidated

Before the first mutation of each operation, the system SHALL revalidate the
state on which its preview depended. If any relevant state has changed, the
system MUST stop the operation before mutation and present a refreshed preview.

#### Scenario: Local repository state changes after planning

- **WHEN** repository identity, current branch, HEAD, index state, worktree
  state, or selected paths differ from the planned preconditions
- **THEN** the operation is rejected without changing repository content and the
  user is told which state changed

#### Scenario: Destination state changes after planning

- **WHEN** an initialization or clone destination is no longer absent or empty,
  or its parent no longer exists
- **THEN** the bootstrap operation is rejected without creating or overwriting
  repository content

#### Scenario: Preconditions still match

- **WHEN** all relevant local and destination preconditions match the preview
- **THEN** the system proceeds with the confirmed operation

### Requirement: Repository lifecycle operations are exclusive

Operations that invalidate the currently opened repository context MUST execute
as the only step in their plan. After successful `.git` metadata removal, the
system SHALL close the repository view and retain the working files.

#### Scenario: Clear metadata with other planned work

- **WHEN** `.git` metadata removal is requested while another operation is
  planned
- **THEN** the system refuses to add the lifecycle operation to that plan

#### Scenario: Clear metadata as a solo operation

- **WHEN** the user confirms an isolated `.git` metadata removal and the
  repository still has no remotes
- **THEN** the system removes only the eligible metadata, closes the repository
  view, and reports that working files were retained

### Requirement: Remote history clearing rejects stale refs

Remote history clearing SHALL refresh the selected remote's branch, tag, and
target-commit state immediately before pushing. The system MUST use atomic
per-ref lease protection and MUST reject drifted remote state before replacing
the target branch.

#### Scenario: Remote refs change after preview

- **WHEN** any planned branch, tag, or target commit differs from the refreshed
  remote state
- **THEN** the push is rejected before target replacement and the user receives
  a refreshed remote preview

#### Scenario: Remote state remains unchanged

- **WHEN** the refreshed refs match the confirmed remote preview
- **THEN** the system performs the atomic leased replacement, verifies that
  only the documented empty history remains, and reports the result

### Requirement: Safety decisions are auditable

The system SHALL record every preview, safety rejection, execution start,
completion, and failure in both applicable normal and detailed logs using the
current interface language, while preserving raw Git output for diagnosis.

#### Scenario: Reject stale state

- **WHEN** execution is rejected because preconditions changed
- **THEN** the user receives a localized explanation and the logs identify the
  operation, changed precondition, and rejection without exposing credentials

#### Scenario: Finish an approved operation

- **WHEN** an approved operation completes or fails
- **THEN** the logs record the final status and any remaining unexecuted steps

### Requirement: Commit identity is ready

The system MUST verify an effective Git author and committer identity before a
commit is planned and again immediately before execution.

#### Scenario: Identity is missing when planning a commit

- **WHEN** the user requests a commit but Git cannot resolve `user.name` or
  `user.email`
- **THEN** the system refuses to add the commit to the plan and explains how to
  configure a repository-local or global Git identity

#### Scenario: Identity changes after the commit is planned

- **WHEN** the effective author or committer identity becomes invalid before the
  queued commit runs
- **THEN** the commit step fails before staging or creating a commit and the
  repository remains unchanged

#### Scenario: Valid identity is available

- **WHEN** effective author and committer identity are available at planning and
  execution time
- **THEN** the commit proceeds through the existing preview and confirmation
  workflow

### Requirement: Remote-write consent is fresh and plan-scoped

Every execution that writes to a remote SHALL require explicit user approval for that specific execution plan. Approval from an earlier plan, a stored preference, or a general prior request MUST NOT authorize a later push, remote ref change, remote-history change, tag operation, or release-asset upload.

#### Scenario: Confirm a plan containing remote writes

- **WHEN** a pending plan contains one or more remote-write steps and the user explicitly confirms that displayed plan
- **THEN** execution may begin once and only for the remote targets shown in that plan

#### Scenario: Attempt a later remote write

- **WHEN** a previous remote-write plan has completed, failed, or been cancelled and a new remote-write request is created
- **THEN** the system requires a new explicit approval before executing the new request

#### Scenario: Plan changes after approval

- **WHEN** any remote, ref, branch, force behavior, or affected history differs from the approved plan
- **THEN** the approval is invalidated and a refreshed preview requires new consent

### Requirement: Remote-write consent identifies every destination

The confirmation surface SHALL identify every remote name, destination URL or platform project, branch or other ref, operation type, and whether history replacement or force behavior is involved before the user can approve the plan.

#### Scenario: Push to multiple remotes

- **WHEN** one plan writes to multiple configured remotes
- **THEN** the confirmation lists every destination and ref before the user approves the combined execution

#### Scenario: Clear remote history

- **WHEN** the user requests a remote-history replacement
- **THEN** the confirmation identifies the remote, project, branch, refs and tags to be removed, retained backup information, and the destructive effect

### Requirement: Danger acknowledgement is operation-specific

The system MUST require an explicit user interaction for each dangerous operation and MUST NOT preselect, inherit, or silently reuse acknowledgement from another operation. Operations with irreversible or history-replacing effects SHALL require the strongest confirmation supported by their preview.

#### Scenario: Confirm a dangerous file operation

- **WHEN** the user plans deletion of tracked, untracked, or ignored content
- **THEN** the dangerous effect requires an unchecked-by-default acknowledgement or equivalent strong confirmation before the step can be added and again before execution

#### Scenario: Clear `.git` metadata

- **WHEN** an eligible repository is prepared for `.git` metadata removal
- **THEN** the operation remains isolated, explains permanent Git-data loss, and requires its own explicit confirmation before execution

#### Scenario: Delete a branch or Stash with force semantics

- **WHEN** a branch or Stash deletion requires force or permanently discards recoverable operational data
- **THEN** the interactive warning identifies the exact target and cannot continue on a preselected acknowledgement

### Requirement: Remote consent is audited

The detailed log SHALL record that the user approved a specific remote-write execution plan, its request identity, every displayed destination, and whether execution started or was rejected before the log omits credentials or other secrets.

#### Scenario: Approve and execute a remote write

- **WHEN** the user approves a valid remote-write plan and execution starts
- **THEN** the detailed log correlates the approval with the same request identity and destination set used by the executed steps

#### Scenario: Cancel before remote execution

- **WHEN** the user closes or rejects the remote-write confirmation
- **THEN** the detailed log records rejection without starting the remote operation

### Requirement: Remote consent and danger acknowledgement are tested

The project SHALL include automated tests proving that remote writes are blocked without fresh plan-scoped approval, every destination is displayed, approvals cannot be reused or bypassed, and danger acknowledgements are per-operation and unchecked by default.

#### Scenario: Run consent regression tests

- **WHEN** the consent and danger-confirmation suite executes
- **THEN** a missing, stale, reused, or incomplete approval fails before any remote or destructive Git command runs
