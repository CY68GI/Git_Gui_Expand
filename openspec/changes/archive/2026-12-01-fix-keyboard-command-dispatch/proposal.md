# Proposal

## Why

Keyboard shortcuts in version 0.11.0 can be received and logged but their visible action can appear late or not appear until unrelated UI activity triggers another frame. The current handler also permits stale or repeated dispatches, so a reliable command path is needed before adding more keyboard and assistive interaction.

## What Changes

- Replace shortcut-specific deferred callbacks with one keyboard command dispatcher that executes each accepted command once.
- Remove dependence on post-frame callbacks that do not request a frame; when a deferred frame is required, explicitly request it and retain at most one pending execution per command.
- Apply modal-route, focus, editable-control, busy-state, selection, and operation-lock checks consistently to every shortcut.
- Match supported key combinations exactly, including modifier keys, and prevent `Ctrl+O` or repository commands from firing through an open modal.
- Route toolbar actions and equivalent shortcuts through the same command definitions so availability rules cannot drift.
- Record command receipt, rejection reason, acceptance, execution start, completion, and failure with a correlation identifier in diagnostic logs.
- Add regression coverage for F2, Delete, `Ctrl+X`, `Ctrl+C`, `Ctrl+V`, `Ctrl+A`, `Ctrl+R`, `Ctrl+O`, and `Ctrl+Shift+U`, including modal and editable-focus isolation.

## Capabilities

### New Capabilities

- `keyboard-command-dispatch`: Defines deterministic keyboard command matching, eligibility, single execution, focus isolation, diagnostics, and regression behavior across the project workspace.

### Modified Capabilities

None.

## Impact

Affects the project-page hardware-key handler, workspace focus and shortcut composition, toolbar command entry points, structured diagnostic logging, and keyboard-focused widget tests. Existing Git preview and confirmation requirements remain unchanged.
