# Proposal

## Why

The project workspace is visually usable, but many interactive elements are identified only by visible text or screen position. Assistive technologies and Codex cannot reliably distinguish left and right explorer rows, determine why a command is unavailable, or verify the complete workspace state without relying on screenshots.

## What Changes

- Add stable semantic identity and deterministic widget keys to explorer panels, file rows, operation buttons, review scopes, dialog actions, and operation-plan controls.
- Expose file and command state through Flutter semantics, including explorer side, relative path, entry kind, selection, Git status, size, availability, and disabled reason.
- Add a searchable `Ctrl+K` command palette that lists localized command names, shortcuts, availability, and rejection reasons while invoking the same command definitions as buttons and keyboard shortcuts.
- Add an explicitly invoked, read-only diagnostic snapshot that can be previewed and copied for troubleshooting, containing current repository context, focus/selection summary, command availability, pending-plan summary, and application state without credentials.
- Keep every mutating Git operation behind the existing preview, explicit confirmation, precondition revalidation, and audit-log requirements.
- Add accessibility, keyboard, localization, and widget regression tests for the new identifiers, semantics, command palette, and diagnostic snapshot.

## Capabilities

### New Capabilities

- `accessible-command-surface`: Defines stable, localized, discoverable controls and read-only diagnostics that support keyboard users, assistive technologies, and Codex without introducing a separate automation API or bypassing safety confirmation.

### Modified Capabilities

None.

## Impact

Affects `ProjectPage`, the file explorer, operation toolbar, review and dialog surfaces, localization catalogs, a shared command catalog or palette, diagnostic-state formatting, documentation, and widget/accessibility tests. The visual layout remains structurally unchanged, and no new network service or hidden command-execution endpoint is introduced.
