# Design

## Context

The current `ProjectPage` installs a global hardware-key handler and defers each matched action through `addPostFrameCallback`. Flutter does not request a frame for that API, so an idle screen can leave the action waiting indefinitely. The same callback pattern also permits multiple callbacks to accumulate before a later frame, which can open duplicate dialogs. Toolbar buttons currently duplicate eligibility rules that the key handler does not consistently enforce.

See `proposal.md` for motivation and `specs/keyboard-command-dispatch/spec.md` for the behavior contract.

## Goals / Non-Goals

**Goals:**

- Establish one command model shared by keyboard shortcuts and toolbar actions.
- Make invocation latency independent of unrelated UI activity.
- Reject unsafe or inapplicable commands without closing or stacking the active interaction.
- Make each accepted invocation traceable from input to final outcome.

**Non-Goals:**

- Adding new Git operations or changing Git command behavior.
- Changing the operation-plan, confirmation, precondition, or remote-history safety model.
- Building the command palette or accessibility surface from `add-accessible-command-surface`.
- Redesigning the project workspace visually.

## Decisions

### Use a declarative command catalog with Flutter shortcut/action routing

Define a stable command descriptor containing a command ID, exact shortcut activator, localized label resolver, availability predicate, and execution callback. Scope a `Shortcuts` plus `Actions` hierarchy around the project page and map each documented activator to a dedicated intent.

This keeps modal and editable-focus behavior in the normal Flutter focus tree. It also gives toolbar buttons and future command-palette entries the same command source. A remaining global `HardwareKeyboard` listener is not kept as a second dispatcher because two routing paths would recreate precedence and duplicate-execution problems.

Alternative considered: retain the global `HardwareKeyboard` handler and add `scheduleFrame()`. This would address frame starvation but would still bypass focus routing, exact modifier ownership, and shared eligibility, so it is insufficient as the final design.

### Model availability as a command decision

Availability is evaluated as one of: available, rejected with a stable reason, or already in flight. Reasons include no repository, modal route, editable focus, no selection, multiple selections, busy, local-operations lock, missing clipboard, or invalid Git context. Both the button renderer and keyboard dispatcher consume the same decision.

Shortcut ownership is exact. A command declares the complete modifier set it accepts; extra modifiers do not fall through to the shorter chord. Project commands also verify that their route is current before dispatch.

### Execute immediately and deduplicate asynchronous commands

Synchronous commands run in the same event turn. Asynchronous commands are started once and tracked by command ID until completion. Repeated key-down input for an in-flight command is rejected as `already-in-flight` rather than queued.

If an action genuinely must wait until another frame, the dispatcher explicitly schedules that frame and retains only one pending transition. No command is represented by an unbounded list of post-frame callbacks.

Alternative considered: use a general queue for every command. That can replay stale selections or actions after the user changes context, so the design uses immediate dispatch plus a single guarded transition only when necessary.

### Keep text editing above project shortcuts

The workspace-level shortcut hierarchy is intentionally subordinate to focused text interactions. Command evaluation checks editable text, selectable text regions such as diff review, the primary focus, and the commit-editing flag so Delete and clipboard chords cannot be stolen from text. When a modal route is current, project commands are rejected before execution and before an asynchronous action is registered.

### Correlate command diagnostics

Generate a monotonic request identifier in the project session. Emit detailed structured events for:

```text
keyboard.command.received
keyboard.command.rejected
keyboard.command.accepted
keyboard.command.started
keyboard.command.completed
keyboard.command.failed
```

Every event carries command ID, shortcut, request ID, interaction context, and reason or elapsed duration when applicable. Existing repository-operation logs continue to audit actual Git mutations; the command log only explains dispatch.

### Test the full focus and modal path

Unit-test the command decision model and add widget tests that mount the workspace, establish a real focus target and selection, send key events, pump the resulting frame, and assert the user-visible surface. The tests must not call command callbacks directly, because that would miss the failure mode that produced the bug.

## Risks / Trade-offs

- **Editable or selectable text shortcuts can be intercepted by an ancestor** -> Keep the project action scope below text interactions, reject both `EditableText` and `SelectableRegion` focus, and test editable fields plus Diff selection for Ctrl+C, Ctrl+V, Ctrl+A, and Delete.
- **Rapid repeated keys can start overlapping asynchronous work** -> Track command IDs as in flight and release them in `finally` blocks.
- **A dialog can open after its page is disposed** -> Recheck mounted state and current route immediately before presenting UI.
- **Declarative shortcuts can differ from toolbar eligibility over time** -> Source both from one command descriptor and test button/shortcut parity.
- **Detailed logs can become noisy** -> Use command-level stage events only, correlate them, and leave raw full Git output to the existing operation logging.
- **Removing the global handler can expose focus holes** -> Autofocus the workspace where appropriate and provide a deterministic way to restore workspace focus after dialogs close.

## Migration Plan

Introduce the command catalog and dispatcher, migrate existing toolbar actions and documented shortcuts, then remove the hardware-key listener and its post-frame helper. No persisted data migration is required. Validate the full keyboard regression suite before release; rollback is limited to reverting the command-dispatch patch because repository data and operation plans are unchanged.

## Open Questions

None.
