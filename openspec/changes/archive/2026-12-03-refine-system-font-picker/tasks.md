# Tasks

## 1. Compact Font Page And Lazy Catalog

- [x] 1.1 Remove installed-font enumeration from settings initialization and add a settings-owned cached catalog future that starts only on the first system-font request; verify a counting fake catalog is called zero times when Settings opens and once across repeated picker opens.
- [x] 1.2 Replace the font page search box and fixed-height mixed font list with the existing bundled-font cards plus one system-font entry showing automatic default or the current named family; verify the widget test finds one system entry and no inline installed-family rows.
- [x] 1.3 Verify the compact font page exposes live preview and 90%/100%/110% controls at the standard 110% dark layout; update the existing font-settings widget and golden assertions to reflect the new page rather than the removed scroll-hint patch.

## 2. Searchable System-Font Picker

- [x] 2.1 Add the dedicated system-font picker dialog with a pinned autofocus search field, loading state, fixed automatic-default row, scrollable lazily built family results, result count, clear-search action, and localized no-match state; verify widget tests cover loading, filtering, clearing, and no-match behavior.
- [x] 2.2 Add explicit picker result modeling so dismissal/cancel remains distinct from choosing automatic system default; verify tests that named selection updates the draft and preview, automatic selection clears the fixed family, and dismissal leaves the draft unchanged.
- [x] 2.3 Preserve a currently saved named family when it is absent from installed or filtered results, and exclude bundled families from named system results; verify tests with missing and duplicate family fixtures.
- [x] 2.4 Ensure long family names remain readable without horizontal clipping and that pointer and keyboard activation share the same selection path; verify layout and widget tests with a representative long family name.

## 3. Accessibility, Localization, And Documentation

- [x] 3.1 Add stable semantic identities for the system-font entry, search, clear action, automatic option, named-family rows, and close/cancel action, with selected, loading, and no-match states exposed; verify semantics tests across locale, theme, and supported font changes.
- [x] 3.2 Add ordered keyboard traversal and activation coverage for search, automatic default, named results, and cancellation; verify keyboard-only widget tests do not depend on pointer coordinates.
- [x] 3.3 Add complete English, Simplified Chinese, and Traditional Chinese semantic keys for every new visible or accessibility string and run `flutter gen-l10n` plus localization validators; verify no copied locale text or parameter mismatch.
- [x] 3.4 Implement a compact measured overflow cue and permanent scrollbar for the font page, showing the cue only when content actually exceeds the viewport; verify standard and constrained-window tests at minimum, default, and maximum font scale.
- [x] 3.5 Add representative light/dark golden coverage for the compact font page and open picker at supported font sizes; verify the picker search, selected row, default row, and essential actions remain unclipped.
- [x] 3.6 Update `docs/ARCHITECTURE.md`, `docs/UX.md`, all three READMEs, and all three user guides to describe the system-font entry, searchable picker, lazy enumeration, selection/cancel behavior, and overflow indicator; verify internal documentation links and three-language terminology checks.

## 4. Integration Verification

- [x] 4.1 Run the focused settings, accessibility, localization, and golden tests and verify all new font-picker scenarios pass without depending on fonts installed on the test host.
- [x] 4.2 Run `flutter analyze`, all localization validators, the complete Flutter test suite, Chinese script checks, and `openspec validate refine-system-font-picker --strict`; verify every gate passes.
- [x] 4.3 Build the Windows release and launch the packaged application from the canonical test environment to verify the Settings font page and system picker render, filter, select, cancel, save, and reopen correctly.
- [x] 4.4 Review the final diff and generated artifacts for unrelated changes, unlocalized strings, duplicated font entries, stale scroll-hint documentation, and accidental build outputs; verify the working tree contains only intended source, test, localization, documentation, and OpenSpec changes.

## Workflow Follow-up

- Review the completed implementation against `specs/font-selection/spec.md` before committing.
- Obtain explicit approval before any production remote push or Release upload.
- Archive this change only after implementation, verification, and review are complete.
