# Design

## Context

The workspace already exposes selected keys and semantics in the review, commit-review, and Git-state surfaces, but the two primary explorer panels and their rows have no deterministic widget identity or consolidated semantic node. Operation buttons are discoverable by visible text only, and there is no single read-only representation of workspace state for troubleshooting.

This change assumes the shared command catalog and dispatcher introduced by `fix-keyboard-command-dispatch`. If implemented afterward as planned, it extends that model rather than creating a second command system.

See `proposal.md` for motivation and `specs/accessible-command-surface/spec.md` for the behavior contract.

## Goals / Non-Goals

**Goals:**

- Make controls uniquely and stably identifiable independent of screen position and localized text.
- Expose enough state for screen readers, keyboard users, tests, and Codex to understand and verify an action.
- Provide a searchable command surface that uses the production command path.
- Provide a safe, explicit, copyable diagnostic view of current UI and repository state.

**Non-Goals:**

- A visual redesign or a second AI-only interface.
- A local HTTP, WebSocket, or CLI endpoint that can execute Git operations.
- Automatic screenshot, log, path, or diagnostic upload.
- Changing Git operation previews, confirmations, or audit requirements.
- Exposing environment variables, credentials, token values, or credential-bearing URLs.

## Decisions

### Use stable logical IDs and Flutter widget keys

Each control receives two related values: a stable logical identifier for semantics/testing and a `ValueKey` for widget identity. IDs use namespaced forms such as `explorer.left.row:<relative-path>`, `command:<command-id>`, `review.scope:<scope>`, and `dialog:<dialog-id>.confirm`.

The explorer side is always part of a row ID, so identical paths in left and right panels do not collide. IDs do not change with language, theme, color, font, or supported responsive layout. Human-readable labels remain localized and separate from the ID.

Alternative considered: use visible text as the automation identity. That fails for duplicate names, localized labels, and controls whose visual labels change without changing intent.

### Expose one meaningful semantic node per interactive control

Wrap each explorer row in one selectable, actionable semantics node. Its label is the localized entry name; its value summarizes kind, Git status, and formatted size; its selected state reflects checkbox selection; its hint describes activation and opening. Decorative icons and duplicated visual text are excluded from the row's accessibility subtree to avoid repetitive announcements.

Panel-level semantics identify left/right side, current relative directory, selected count, loading/empty/error state, and available navigation. Operation buttons expose localized action, shortcut, enabled state, and unavailable reason.

Alternative considered: expose every visual text fragment independently. That creates noisy traversal and makes a logical row appear as several unrelated controls.

### Extend the command descriptor with accessibility metadata

The shared command descriptor gains localized label, description, shortcut text, semantic identifier, and a function returning the current unavailable reason. Buttons, shortcuts, and the command palette consume those fields. Selecting a palette entry invokes the dispatcher; the palette never calls repository services or Git commands directly.

The `Ctrl+K` command is itself a command with modal and editable-focus eligibility. The palette is presented as a dialog-sized overlay with a focused search field and a scrollable result list. Search considers localized label, stable command ID, and shortcut text; available commands are ordered before unavailable commands without hiding either group.

The palette closes first, then invokes the selected command through the single-dispatcher boundary so a command that opens another dialog cannot produce nested duplicate overlays.

### Generate diagnostics from an immutable snapshot DTO

A dedicated serializer accepts an immutable workspace diagnostic snapshot and produces versioned pretty-printed JSON. The DTO is assembled from current application state rather than from raw files, environment variables, logs, clipboard contents, or Git process output. It contains:

- application and snapshot schema versions;
- repository display name and local path;
- current branch and whether an upstream exists;
- active explorer side and selected relative paths;
- command IDs with availability reasons;
- pending-plan command IDs and non-sensitive summaries;
- busy, loading, error, and review-visible state.

Remote information is limited to configured remote names and sanitized host/URL text without user information or tokens. The preview dialog shows the exact generated text in a selectable read-only field. Copying uses the platform clipboard service. Detailed logging records the snapshot schema version, field names, and character count, but not copied values.

Alternative considered: automatically copy state to the clipboard whenever requested. The preview boundary is retained so the user can see potentially sensitive local paths before sharing them.

### Keep assistance on the normal operation path

Semantic actions and palette entries call the same command dispatcher as buttons and shortcuts. Mutating commands continue into the existing controller and operation-plan path. The diagnostic snapshot is serialized only and has no action that can execute its contents.

### Test through accessibility and production interaction paths

Widget tests enable semantics, inspect labels/states/identifiers, and invoke controls through taps or keyboard events. Tests verify that localized text changes do not change logical IDs; that left/right duplicates remain distinct; that palette search and disabled reasons are announced; that diagnostic JSON excludes sensitive values; and that a mutating palette command still opens the existing confirmation surface.

## Risks / Trade-offs

- **Semantic duplication makes screen-reader navigation noisy** -> Use one container node per row and exclude decorative or repeated descendants.
- **Raw relative paths contain unusual characters** -> Treat them as opaque string data in keys and semantics; use matching rather than path parsing.
- **The command palette can drift from buttons** -> Source label, shortcut, and eligibility from the shared descriptor and test parity.
- **Diagnostics may include sensitive local paths** -> Require an explicit request and preview; redact credentials and never auto-upload or log snapshot content.
- **Nested overlays can fail when a palette action opens a dialog** -> Close the palette and dispatch through one guarded transition.
- **Localized search may be inconsistent across languages** -> Include stable IDs and aliases in matching while displaying only active-language text, then validate catalogs and tests in all three supported locales.
- **Small windows may make the palette cramped** -> Use constrained full-screen presentation on narrow layouts while preserving focus order and scrolling.

## Migration Plan

Add the command accessibility metadata and semantic identifiers before exposing the palette. Instrument existing explorer and operation surfaces, add the diagnostic serializer and preview, then add the palette. No persisted data migration is required. Verify existing localization completeness and Git safety tests before release; rollback can remove the new surface without changing repository data.

## Open Questions

None.
