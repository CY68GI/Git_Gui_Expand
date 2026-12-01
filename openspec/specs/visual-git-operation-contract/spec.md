# visual-git-operation-contract Specification

## Purpose

Defines a visual-first, Git-native interaction contract so users and assistive tools can discover, understand, confirm, execute, and verify Git work without relying on hidden commands or undocumented filesystem substitutes.

## Requirements

### Requirement: Every supported Git capability has a visible entry

The system SHALL expose every supported Git capability through a visible interface control or a discoverable visual command surface. Keyboard shortcuts, command identifiers, and future AI-assisted access MAY accelerate an operation but MUST NOT be the only way to discover or invoke it.

#### Scenario: Discover a supported Git operation

- **WHEN** the application supports a Git operation for the active repository context
- **THEN** the user can locate that operation through a visible button, menu, dialog, or searchable command surface

#### Scenario: Use a keyboard shortcut

- **WHEN** a visible Git operation has a keyboard shortcut
- **THEN** the shortcut invokes the same command identity and visible workflow as the interface control

### Requirement: Git effects are understandable before execution

A Git operation SHALL display a human-readable summary of its target, affected paths or refs, relevant remote and branch, expected effect, and current executable state before any mutation occurs.

#### Scenario: Preview a file operation

- **WHEN** the user requests a move, copy, rename, or delete
- **THEN** the preview identifies every affected path and explains the resulting worktree and index effect

#### Scenario: Preview a remote operation

- **WHEN** the user requests fetch, pull, push, or a remote history change
- **THEN** the preview identifies the remote and branch and explains what local or remote refs may change

#### Scenario: Operation is unavailable

- **WHEN** a visible Git operation cannot run in the current state
- **THEN** the interface explains the blocking condition instead of silently doing nothing

### Requirement: Execution progress and outcomes are visible

The system SHALL show the current operation step, completed steps, remaining steps, and final localized result while the detailed log retains raw Git diagnostics.

#### Scenario: Execute a multi-step plan

- **WHEN** a confirmed plan begins execution
- **THEN** the interface identifies the active step and updates completed and remaining steps until success or failure

#### Scenario: Git command fails

- **WHEN** a planned Git command fails
- **THEN** the interface displays the failed step and provides visible access to technical diagnostics without presenting the operation as successful

### Requirement: Repository mutations are Git-native

For capabilities Git can perform, the system MUST mutate repository files, the index, refs, Stashes, branches, tags, or remotes through Git commands rather than substituting an independent filesystem implementation.

#### Scenario: Move or rename a path

- **WHEN** the user moves or renames repository content
- **THEN** the mutation is performed through Git-native path or index operations

#### Scenario: Commit and push

- **WHEN** the user confirms staging, committing, or pushing
- **THEN** the repository state is changed by the corresponding Git workflow rather than direct ref-file or object-store editing

### Requirement: Non-Git exceptions are explicit and auditable

The system SHALL maintain a documented allowlist for work Git does not provide. The allowlist MUST cover Git-equivalent copy behavior, `.git` metadata removal, clipboard and operating-system integration, and portable application-data maintenance, and MUST NOT be used to bypass a Git command that can perform the operation.

#### Scenario: Copy has no native Git command

- **WHEN** the user copies repository content and Git has no native copy command
- **THEN** the implementation uses documented Git index or plumbing behavior and records the operation in Git and application logs

#### Scenario: Remove `.git` metadata

- **WHEN** the user requests `.git` metadata removal for an eligible repository
- **THEN** the filesystem exception is allowed only after the existing lifecycle preview, danger acknowledgement, and eligibility checks succeed

#### Scenario: Open a system integration

- **WHEN** the user opens the repository in File Explorer or launches a file in its default application
- **THEN** the operating-system integration is treated as a non-repository exception and no worktree content is mutated

### Requirement: Visual completeness is regression tested

The project SHALL include automated tests that verify visible entry points, understandable unavailable states, progress and outcome presentation, shortcut/button command parity, Git-native command execution, and approved non-Git exceptions for supported operations.

#### Scenario: Add a Git capability

- **WHEN** a new Git capability is added to the product
- **THEN** its visual entry point, preview, disabled reason, outcome surface, and Git-native path are covered by automated checks
