# git-change-review Specification

## Purpose

Provides a visual, read-only view of repository changes so users can inspect
text edits, Git state, and file scope before performing another Git operation.

## Requirements

### Requirement: Review is strictly read-only

The system SHALL inspect and display repository changes without modifying the
worktree, index, refs, remotes, or repository configuration.

#### Scenario: Open a changed file

- **WHEN** a user selects a changed file in the review interface
- **THEN** the system displays that file's diff and leaves repository state
  unchanged

#### Scenario: Refresh review data

- **WHEN** the user refreshes or reopens the review surface
- **THEN** the system re-reads Git state without staging, discarding, or
  committing any change

### Requirement: Review exposes three comparison scopes

The system SHALL let users inspect unstaged worktree changes, staged index
changes, and all changes from `HEAD` to the worktree when a commit exists.

#### Scenario: View unstaged changes

- **WHEN** the user selects the unstaged scope
- **THEN** the system shows the difference between the worktree and index

#### Scenario: View staged changes

- **WHEN** the user selects the staged scope
- **THEN** the system shows the difference between the index and `HEAD`

#### Scenario: View combined changes

- **WHEN** the user selects the combined scope and the repository has a commit
- **THEN** the system shows the total difference between `HEAD` and the
  worktree

#### Scenario: Repository has no commit

- **WHEN** the selected scope requires `HEAD` but the branch is unborn
- **THEN** the system shows an explicit unavailable state instead of an
  incorrect empty diff

### Requirement: Git state progression is visible

The review interface SHALL represent Working Tree, Index, Local Branch, and
Remote as a connected state chain with relevant counts and tracking state.

#### Scenario: Repository has staged and unstaged files

- **WHEN** the change list contains both staged and unstaged files
- **THEN** each state is distinguishable in the chain and file list by text,
  status code, and color-independent visual cues

#### Scenario: Local branch tracks a remote branch

- **WHEN** the current branch has an upstream
- **THEN** the chain shows the upstream name and ahead/behind counts

#### Scenario: No upstream or detached HEAD exists

- **WHEN** the branch has no upstream or the repository is in detached HEAD
- **THEN** the chain labels that state without hiding local change information

### Requirement: Text diffs are rendered structurally

The system SHALL render text diffs as file sections containing hunk headers,
old and new line numbers, and distinguishable added, deleted, and context
lines, rather than exposing a single unstyled Git output block.

#### Scenario: Render a modification

- **WHEN** a text file contains added, deleted, and unchanged lines
- **THEN** each line is presented with its correct type and available line
  number

#### Scenario: Render multiple hunks

- **WHEN** a text file has multiple separated hunks
- **THEN** each hunk is displayed as a distinct section in source order

#### Scenario: Rename or deletion changes paths

- **WHEN** a changed file has a previous path or has been deleted
- **THEN** the review identifies the original path and current path where
  available

### Requirement: Special files fail safely

The system SHALL represent untracked text files as additions and SHALL avoid
rendering binary data or unbounded large diffs as ordinary text.

#### Scenario: Review an untracked text file

- **WHEN** the selected file is untracked text
- **THEN** the review displays its content as a new-file diff

#### Scenario: Review a binary file

- **WHEN** Git identifies the selected change as binary
- **THEN** the interface shows a localized binary-file notice without binary
  bytes

#### Scenario: Diff exceeds the review limit

- **WHEN** a text diff exceeds the configured size or line limit
- **THEN** the interface explains the limit and shows a safe summary rather
  than freezing or truncating without notice

### Requirement: Review layout remains usable across supported settings

The system SHALL present review in a resizable dock on wide windows and a
full-screen surface on constrained windows, while preserving keyboard access,
selection, scrolling, themes, and supported font sizes.

#### Scenario: Resize the review area

- **WHEN** the user resizes the review area within supported bounds
- **THEN** the file list and diff remain readable without overlap or clipped
  controls

#### Scenario: Use a constrained window

- **WHEN** available width cannot support both explorers and the review dock
- **THEN** the review opens as a full-screen surface that can be closed to
  return to the file workspace

#### Scenario: Navigate by keyboard

- **WHEN** the review has focus
- **THEN** the user can move between changed files and scroll diff content
  without a pointer

### Requirement: Review states are localized and current

The system SHALL render labels and status messages through the active locale
catalog and MUST distinguish loading, empty, unavailable, and Git failure
states without presenting stale file content as current.

#### Scenario: Change comparison scope

- **WHEN** the user changes the comparison scope
- **THEN** the interface shows a loading state and replaces the previous diff
  only after the new result is ready

#### Scenario: No changes exist

- **WHEN** the selected scope contains no files
- **THEN** the review shows a localized empty state rather than a blank panel

#### Scenario: Git diff fails

- **WHEN** the Git command cannot produce diff data
- **THEN** the interface shows a localized error, keeps raw diagnostics
  available, and does not display the failed result as an empty diff

### Requirement: Diff execution is deterministic and path-safe

The system SHALL obtain review data through non-interactive Git commands with
external diff drivers, text conversion filters, and terminal color disabled.
Selected repository paths MUST be passed as path arguments after an option
terminator.

#### Scenario: Repository configures an external diff driver

- **WHEN** a review command runs in a repository with external diff settings
- **THEN** those settings do not execute and the system uses Git's ordinary
  textual diff output

#### Scenario: Selected path begins with a dash

- **WHEN** a valid repository file path begins with a dash or resembles an
  option
- **THEN** the system treats it as a path and does not execute it as a Git
  option
