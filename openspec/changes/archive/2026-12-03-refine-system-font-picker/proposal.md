# Proposal

## Why

The font settings page currently places every bundled and installed system font inside one fixed-height list. This machine reports 257 installed font families, so the list dominates the page and pushes font preview and font-size controls below the fold. The existing scroll hint describes the symptom instead of providing a compact selection workflow.

## What Changes

- Keep the three bundled UI font choices visible on the font settings page.
- Replace the on-page system-font list with one compact "system fonts" entry that displays the current system-default or selected system family.
- Open a dedicated system-font picker dialog with search pinned above a scrollable result list.
- Load installed system fonts only when the picker is first opened, reuse the loaded catalog for later openings, and keep selection valid if a saved font is absent from the filtered results.
- Put "System default (automatic)" first, show the current selection, filtering count, loading state, clear-search action, and localized no-match state.
- Return the chosen family to the settings draft and close the picker on selection; closing or cancelling the picker leaves the draft unchanged.
- Keep font preview and the 90%/100%/110% size controls on the main font page, with responsive scrolling only when the window still requires it.
- Update English, Simplified Chinese, and Traditional Chinese resources, UI tests, golden images, architecture/UX documentation, and user guides.

## Capabilities

### New Capabilities

- `font-selection`: Defines the compact font-settings surface, the searchable system-font picker, selection and cancellation semantics, large-catalog performance, localization, accessibility, and responsive layout behavior.

### Modified Capabilities

None. Existing selected-font rendering and accessible dialog-action contracts continue to apply without requirement changes.

## Impact

- Font settings UI in `lib/features/dialogs/settings_dialog.dart`.
- Existing `FontCatalogService` as the installed-font source; its public loading contract remains compatible.
- Localization catalogs and generated localization bindings.
- Widget, accessibility, layout, and golden tests for the settings dialog and font picker.
- `docs/ARCHITECTURE.md`, `docs/UX.md`, README font summaries, and the three user guides.
