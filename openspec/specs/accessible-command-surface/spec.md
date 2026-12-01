# accessible-command-surface Specification

## Purpose

Provides localized, deterministic, keyboard-accessible controls and read-only workspace diagnostics so people, assistive technologies, automated UI tests, and Codex can identify the same state and commands without relying on screen coordinates or a parallel automation interface.

## Requirements

### Requirement: Controls have deterministic identities

The system SHALL assign stable logical identities to explorer panels, file rows, operation buttons, review controls, dialog actions, and operation-plan controls. An identity MUST remain stable across localization, theme, font, and supported layout changes and MUST distinguish duplicate paths in the left and right explorers.

#### Scenario: Identify duplicate explorer paths

- **WHEN** the same relative path appears in both explorer panels
- **THEN** each row exposes a distinct identity containing its explorer side and logical path

#### Scenario: Change language or theme

- **WHEN** the active language, appearance mode, color scheme, or font changes
- **THEN** the logical identity of an unchanged control remains stable

### Requirement: Interactive state is exposed semantically

The system SHALL expose accessible names, roles, current states, and contextual values for interactive workspace controls. Explorer rows MUST expose at least their side, relative path, file or directory kind, selection state, Git status when available, and formatted size when available.

#### Scenario: Inspect an explorer row

- **WHEN** an assistive technology focuses a file row
- **THEN** it receives the localized file identity, selection state, file kind, Git status, size, and available open action

#### Scenario: Inspect an operation button

- **WHEN** an assistive technology focuses Cut, Copy, Paste, Rename, Delete, Commit, Push, or Review
- **THEN** it receives the localized action name and shortcut, plus enabled or unavailable state

### Requirement: Unavailable commands explain why

The system SHALL expose a localized reason when a workspace command is unavailable. The reason MUST describe the blocking condition without exposing secrets and MUST match the eligibility decision used by buttons and keyboard shortcuts.

#### Scenario: Rename is unavailable

- **WHEN** zero or multiple explorer entries are selected
- **THEN** Rename is unavailable and its accessibility state and command palette entry explain that exactly one entry is required

#### Scenario: Repository is busy

- **WHEN** a locking repository operation is active
- **THEN** affected commands are unavailable and report the busy or locking condition instead of silently failing

### Requirement: Command palette is searchable and accessible

The system SHALL open a localized command palette with `Ctrl+K` while the repository workspace is the active context. The palette SHALL support text search, keyboard navigation, screen-reader announcements, shortcut display, availability state, and disabled reasons, and it MUST use the same command definitions as the toolbar and keyboard shortcuts.

#### Scenario: Search by command name

- **WHEN** the user opens the command palette and enters a matching localized command name
- **THEN** the palette filters to matching commands and preserves their shortcut and availability information

#### Scenario: Run an available command

- **WHEN** the user selects an available command from the palette
- **THEN** the command executes through its normal button or shortcut path and all existing confirmation rules still apply

#### Scenario: Encounter a modal or editable focus

- **WHEN** a modal is current or editable text owns focus and the user presses `Ctrl+K`
- **THEN** the palette does not displace that active interaction context

### Requirement: Diagnostic state is read-only and user initiated

The system SHALL provide an explicitly invoked diagnostic snapshot preview that the user can copy. The snapshot MUST summarize the current repository, branch, active explorer side, selected paths, command availability, pending operation plan, and loading or error state using structured human-readable text without mutating the repository or reading credentials.

#### Scenario: Preview diagnostics

- **WHEN** the user opens the diagnostic snapshot action
- **THEN** the system displays the exact text that may be copied and makes no repository change

#### Scenario: Copy diagnostics

- **WHEN** the user confirms copying the previewed snapshot
- **THEN** the same text is placed on the system clipboard and the detailed log records that a snapshot was generated without logging sensitive values

#### Scenario: Snapshot with a pending plan

- **WHEN** the workspace contains pending operation-plan steps
- **THEN** the snapshot lists command identities and summaries for those steps but does not execute them

### Requirement: Accessibility does not bypass operation safety

Commands invoked through semantic actions, the command palette, or diagnostic controls SHALL use the existing repository operation path. No new hidden network service, unrestricted command endpoint, or confirmation-bypass mode SHALL be introduced.

#### Scenario: Trigger a mutation from assistance

- **WHEN** an assistive or automated action requests a staging, commit, push, branch, Stash, remote, file, or lifecycle mutation
- **THEN** the system presents the existing preview and requires the same explicit confirmation and precondition revalidation as a pointer or shortcut invocation

#### Scenario: Inspect diagnostic output

- **WHEN** the diagnostic snapshot is generated
- **THEN** it remains read-only and cannot be used as an execution request

### Requirement: New accessible text is localized

All static command-palette, accessibility-hint, disabled-reason, and diagnostic-preview text SHALL use semantic localization keys available in English, Simplified Chinese, and Traditional Chinese.

#### Scenario: Switch locale

- **WHEN** the user switches among supported languages
- **THEN** command names, search matches, semantic labels, disabled reasons, and diagnostic-preview labels update without leaving another supported language in the active surface

### Requirement: Accessibility contracts are regression tested

The system SHALL include automated tests that verify deterministic identities, localized semantics, command-palette search and execution, disabled reasons, diagnostic-snapshot contents, and preservation of operation confirmation.

#### Scenario: Run accessible-surface tests

- **WHEN** the accessibility and command-surface test suite runs
- **THEN** failures identify the affected identity, semantic state, command behavior, or safety boundary
