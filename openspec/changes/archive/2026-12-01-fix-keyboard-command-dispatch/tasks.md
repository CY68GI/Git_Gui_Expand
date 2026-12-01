# Tasks

## 1. Command Model

- [x] 1.1 Define stable command IDs, exact shortcut activators, labels, and eligibility results for Cut, Copy, Paste, Rename, Delete, Refresh, Select All, Push, and Open Repository; verify unit tests cover exact-modifier matching and each rejection reason.
- [x] 1.2 Implement a single command dispatcher with a monotonic request ID, synchronous execution, asynchronous in-flight tracking, and guarded frame scheduling; verify tests prove a repeated command starts at most once and an idle command dispatches without unrelated activity.
- [x] 1.3 Add localized command outcome resolution for unavailable selection, clipboard, busy, locking, and context states; verify no new user-facing literal bypasses the three locale catalogs.

## 2. Focus Routing And Migration

- [x] 2.1 Add the workspace `Shortcuts` and `Actions` hierarchy with a deterministic autofocus target and restore-focus behavior; verify widget tests can invoke an eligible command with a real focused workspace and one pumped frame.
- [x] 2.2 Migrate every existing toolbar action and documented shortcut to the shared command descriptors; verify button/shortcut parity tests and a code search show no duplicated eligibility switch remains in the hardware-key path.
- [x] 2.3 Enforce modal, editable/selectable-text focus, busy, local-operations-lock, and current-route precedence for every command, including `Ctrl+O`; verify tests cover an open dialog, commit text focus, selectable diff text, operation busy state, and extra modifiers such as `Ctrl+Shift+O`.
- [x] 2.4 Remove the global hardware-key handler and the unscheduled post-frame shortcut helper after migration; verify no command route depends on `addPostFrameCallback` without an explicit `scheduleFrame` and the existing review keyboard behavior still passes.

## 3. Diagnostics And Guidance

- [x] 3.1 Emit correlated detailed-log stages for receipt, rejection, acceptance, start, completion, and failure with command ID, shortcut, context, reason, and elapsed time; verify log tests assert correlation and exclude credentials.
- [x] 3.2 Update the keyboard and troubleshooting sections of the user guides and UX documentation in all maintained language variants; verify documented shortcuts, text-selection precedence, and unavailable-state behavior match the implemented command catalog.

## 4. Regression And Integration

- [x] 4.1 Add workspace-level regression tests for `Ctrl+O`, `Ctrl+X`, `Ctrl+C`, `Ctrl+V`, `F2`, Delete, `Ctrl+A`, `Ctrl+R`, and `Ctrl+Shift+U`; verify each test fails when the dispatcher is deliberately bypassed and passes through the production command path.
- [x] 4.2 Add the duplicate-rename regression test that sends `F2` repeatedly before pumping the dialog; verify exactly one rename dialog and no later queued dialog appear.
- [x] 4.3 Run `flutter analyze` and the complete Flutter test suite; verify there are no analyzer errors, test failures, or generated localization validation failures.
- [x] 4.4 Perform a Windows smoke test in a disposable Git repository with detailed logging enabled; verify F2 and the other documented shortcuts respond on the next frame, one dialog appears per request, and log request IDs link receipt through completion.
- [x] 4.5 Add regression coverage for focused `SelectionArea`/`SelectableRegion` text so `Ctrl+C`, `Ctrl+A`, and Delete remain owned by text selection and never execute explorer commands.
