# keyboard-command-dispatch Specification

## Purpose

Provides deterministic, immediate, context-aware keyboard command behavior across the repository workspace so documented shortcuts cannot be lost, duplicated, or executed in the wrong interaction context.

## Requirements

### Requirement: Accepted commands execute promptly

The system SHALL execute an accepted keyboard command without waiting for unrelated animation, pointer movement, repaint, or subsequent input. A deferred execution step, if required, MUST explicitly request the frame needed to complete that command.

#### Scenario: Open rename from an idle workspace

- **WHEN** the project workspace is idle, exactly one file is selected, and the user presses `F2`
- **THEN** the rename dialog opens on the resulting frame without requiring another key press or pointer movement

#### Scenario: Execute from an otherwise static screen

- **WHEN** no animation or scheduled frame is active and the user invokes a supported command
- **THEN** the command remains scheduled until it is accepted or rejected rather than remaining indefinitely behind an unscheduled frame callback

### Requirement: Accepted commands execute once

The system SHALL execute each accepted command at most once per command request and MUST prevent duplicate pending executions of the same command.

#### Scenario: Press rename repeatedly while opening

- **WHEN** the user presses `F2` more than once before the first requested dialog becomes interactive
- **THEN** at most one rename dialog opens and no hidden duplicate dialog remains queued

#### Scenario: Reuse a command after completion

- **WHEN** a command has completed and its surface is closed
- **THEN** a new user invocation may execute the command again

### Requirement: Shortcut matching is exact

The system SHALL match the documented key and modifier combination exactly. An input with an additional conflicting modifier MUST NOT invoke the shorter documented shortcut.

#### Scenario: Extra modifier is present

- **WHEN** the user presses `Ctrl+Shift+O` where only `Ctrl+O` is documented
- **THEN** the open-repository command does not run

#### Scenario: Documented chord matches

- **WHEN** the active workspace accepts `Ctrl+Shift+U` and that exact chord is pressed
- **THEN** the push-to-plan command is evaluated using its normal eligibility rules

### Requirement: Modals and text interactions take precedence

Project-level commands SHALL NOT replace, stack over, or interfere with an active modal route, text editing, or selectable text. Commands that conflict with the focused text interaction MUST leave the key event to that interaction.

#### Scenario: Invoke a command over an open dialog

- **WHEN** a modal dialog is current and the user presses `Ctrl+O`, `F2`, Delete, or another project shortcut
- **THEN** the project command is rejected, no new dialog is opened, and the current modal remains in control

#### Scenario: Edit commit text

- **WHEN** a text input owns focus and the user presses a standard editing key such as `Ctrl+C`, `Ctrl+V`, or Delete
- **THEN** text editing receives the key and the file-explorer command does not run

#### Scenario: Copy selectable review text

- **WHEN** a focused selectable text region, such as the diff review surface, is active and the user presses `Ctrl+C`, `Ctrl+A`, or Delete
- **THEN** the selectable text interaction receives the key and no explorer copy, select-all, or delete command runs

#### Scenario: Return to the workspace

- **WHEN** the modal closes or editable focus is released and the workspace regains focus
- **THEN** context-compatible project shortcuts become available again without restarting the workspace

### Requirement: Buttons and shortcuts share eligibility

Toolbar actions and their equivalent shortcuts SHALL use the same command identity, eligibility predicate, and rejection reason. A command unavailable through a disabled button MUST NOT dispatch through its shortcut.

#### Scenario: Rename without a selection

- **WHEN** no entry is selected and the user presses `F2`
- **THEN** no rename dialog is added and the user receives the same localized unavailable outcome used by the disabled rename action

#### Scenario: Invoke while an operation is active

- **WHEN** the repository is busy or a locking operation is in progress and its toolbar equivalent is disabled
- **THEN** the shortcut is rejected before creating a new operation or dialog

### Requirement: Command outcomes are diagnosable

The system SHALL write correlated detailed-log events for command receipt, acceptance or rejection with a reason, execution start, completion, and failure. Logs MUST identify the command and shortcut without exposing credentials.

#### Scenario: Diagnose a rejected command

- **WHEN** a command is rejected because a modal, editable focus, busy state, or invalid selection prevents it
- **THEN** the detailed log records the stable command identity, request correlation identifier, and rejection reason

#### Scenario: Diagnose a successful command

- **WHEN** a command is accepted and runs to completion
- **THEN** the detailed log links its receipt, start, and final status using the same request correlation identifier

### Requirement: Documented shortcuts remain covered

The system SHALL provide automated workspace-level coverage for `Ctrl+O`, `Ctrl+X`, `Ctrl+C`, `Ctrl+V`, `F2`, Delete, `Ctrl+A`, `Ctrl+R`, and `Ctrl+Shift+U` under eligible and ineligible focus or selection states.

#### Scenario: Run keyboard regression tests

- **WHEN** the keyboard command test suite runs
- **THEN** failures identify the affected shortcut behavior, including modal isolation, editable-focus isolation, duplicate prevention, and expected command outcome
