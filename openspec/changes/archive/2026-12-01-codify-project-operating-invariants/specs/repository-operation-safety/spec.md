# Spec Delta

## ADDED Requirements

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
