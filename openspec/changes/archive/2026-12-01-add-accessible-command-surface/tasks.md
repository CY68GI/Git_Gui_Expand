# Tasks

## 1. Stable Identities

- [x] 1.1 Define a namespaced logical-ID scheme for explorer panels, rows, commands, review controls, dialogs, and operation-plan actions; verify unit tests prove IDs are deterministic and left/right duplicate paths are distinct.
- [x] 1.2 Add stable widget keys and consolidated semantics to both explorer panels and every explorer row, including side, path, kind, selection, Git status, formatted size, and open hint; verify semantics tests inspect duplicate rows across locale, theme, color, and font changes.
- [x] 1.3 Add stable keys and semantic enabled/disabled state to Cut, Copy, Paste, Rename, Delete, Commit, Push, Review, review-scope, dialog-action, and operation-plan controls; verify widget and semantics tests locate each control without using localized text.

## 2. Availability And Localization

- [x] 2.1 Extend the shared command metadata with accessible label, description, shortcut, semantic identifier, and unavailable reason; verify command, button, and keyboard tests use the same availability result.
- [x] 2.2 Add all new command-palette, semantic-hint, disabled-reason, diagnostic-preview, and copy outcomes as semantic keys in English, Simplified Chinese, and Traditional Chinese; verify localization completeness, placeholder, and script-quality checks pass.
- [x] 2.3 Update user guides and UX documentation for stable accessibility navigation, `Ctrl+K`, unavailable-command explanations, and diagnostic copying in every maintained language variant; verify documented labels and shortcuts match the active locale catalogs.

## 3. Command Palette

- [x] 3.1 Implement `Ctrl+K` as a command-dispatcher command with modal and editable-focus rejection; verify tests show it does not displace a dialog or text field and opens without additional UI activity while the workspace is active.
- [x] 3.2 Build the localized searchable palette with keyboard navigation, focus restoration, shortcut display, available-first ordering, and accessible disabled reasons; verify tests cover mouse and keyboard selection, no-match state, and screen-reader semantics.
- [x] 3.3 Route palette execution through the production command path after closing the palette; verify at least one file mutation, one push-style operation plan, and one ordinary read-only command retain their existing confirmation and outcome behavior.

## 4. Read-Only Diagnostics

- [x] 4.1 Define an immutable diagnostic-snapshot model and serializer containing schema/app versions, repository and branch context, explorer selection, command availability, pending-plan summaries, and loading/error state; verify serializer tests produce deterministic versioned JSON.
- [x] 4.2 Redact credentials and sensitive remote URL components from diagnostic output and exclude environment variables, tokens, logs, clipboard data, and Git process output; verify fixtures containing credential-bearing URLs never expose user information or secrets.
- [x] 4.3 Add an explicit diagnostic-preview action with selectable read-only text and a copy confirmation; verify copying places exactly the previewed text on the clipboard and detailed logging records metadata rather than snapshot content.
- [x] 4.4 Verify the diagnostic action is read-only and cannot execute pending operations; verify widget tests confirm repository state, plan steps, and controller state remain unchanged after preview and copy.

## 5. Integration And Accessibility Regression

- [x] 5.1 Add accessibility regression tests for control roles, labels, identifiers, selected/expanded states, enabled states, disabled reasons, focus order, and keyboard activation across the project workspace.
- [x] 5.2 Add localization tests that switch through English, Simplified Chinese, and Traditional Chinese and verify logical IDs remain stable while palette names, search results, semantics, and diagnostic labels update.
- [x] 5.3 Run `flutter analyze`, the complete Flutter test suite, localization validators, and relevant golden/layout tests; verify no analyzer, test, localization, clipping, or supported-font-size regression remains.
- [x] 5.4 Perform a Windows smoke test using the accessibility tree and screenshot verification together; verify Codex can distinguish left/right rows, invoke `Ctrl+K`, read disabled reasons, copy diagnostics, and confirm every tested mutation still presents the existing safety surface.
