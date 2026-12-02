# Design

## Context

See `proposal.md` for motivation and `specs/font-selection/spec.md` for behavior. The current settings state loads `FontCatalogService.loadInstalledFonts()` during dialog initialization, then renders bundled fonts, the automatic default, and every installed family in one fixed-height list. A representative Windows machine reports 257 families. The settings content already supports scrolling, but the large inline catalog consumes the space needed by live preview and font-size controls.

The persistence model remains unchanged: an empty family string means the platform-default font, a non-empty string names a font family, and the main Settings Save action persists the draft. Existing bundled fonts, font-size bounds, app-wide font application, and guide typography do not change.

## Goals / Non-Goals

**Goals:**

- Make the main font page compact regardless of installed-font count.
- Keep bundled font choices directly discoverable.
- Provide one system-font entry and a dedicated searchable picker with clear loading, filtering, selection, and cancellation behavior.
- Avoid font enumeration until the user requests the system picker.
- Preserve keyboard access, semantic identities, localization completeness, and supported light/dark and font-scale layouts.

**Non-Goals:**

- Adding or removing bundled fonts.
- Changing the 90%/100%/110% font-size choices or persisted settings schema.
- Replacing `FontCatalogService` or adding system font installation.
- Loading per-family previews beyond rendering the family name in its own typeface.
- Redesigning unrelated settings pages.

## Decisions

### Use a compact page entry plus a dedicated picker dialog

The font page will keep the three bundled cards and replace the entire system-font group with one focusable row. The row shows the current draft state: automatic system default or the selected family name. It opens a separate picker dialog through `showDialog`.

This keeps short, frequently used bundled choices visible while giving the large installed catalog a bounded surface. Keeping all fonts in an expandable region on the settings page was rejected because it would continue to compete with preview and font-size controls. Combining bundled and system fonts in one dialog was considered, but it is a larger navigation change than this problem requires.

### Represent picker results explicitly

The picker will return a small selection value whose `family` field is `null` only for the automatic system default. A `null` dialog result means the user cancelled or dismissed the picker. This avoids using a nullable string for both “cancel” and “automatic default,” which would make those outcomes indistinguishable.

Selecting either the automatic option or a named family returns immediately and updates `_draft.fontFamily`. The picker itself does not persist settings. Settings-level Cancel still discards the whole draft, while Settings Save persists the selected value.

### Cache one catalog future in the settings session

The settings state will stop calling `_loadFonts()` from `initState`. On the first system-picker request it stores the `Future<List<String>>` from `FontCatalogService.loadInstalledFonts()`, and subsequent opens reuse that future and result. The picker receives the future and renders a localized loading state until completion.

This avoids starting PowerShell or `fc-list` merely because Settings opened and avoids repeatedly enumerating fonts. Persisting a catalog to disk was rejected because installed fonts can change while the application is running and the service is fast enough to cache for one settings session.

### Use one virtualized result list with a pinned search field

The picker is a constrained `Dialog` containing a header, an autofocus search field, a fixed automatic-default row, a current-selection notice when needed, and an `Expanded` result list using lazy item construction. The search field is outside the list so it stays visible. Search matching is case-insensitive over family names, with an explicit clear action.

The automatic-default row is never filtered away. Built-in families are excluded from named system results, matching current behavior and preventing duplicate choices. If the draft references a family absent from the installed/filtered result set, the picker inserts or separately labels that current family so the user can see that the draft value is retained.

### Keep overflow feedback outside the compact content flow

The font page remains scrollable for small windows or maximum text scale, but the large inline “more below” panel is removed from its initial layout. The settings page will provide a small localized overflow indicator and always-visible scrollbar only when overflow actually exists, so the cue does not itself re-create the content-height problem.

The existing generic scroll hint will remain available for any other page that still needs it. No unrelated settings-page ordering or content is changed.

### Keep picker controls accessible and deterministic

The system-font row, search field, clear action, automatic option, named-family rows, and close/cancel action receive stable dialog identities. Named-family identities are derived from the family name rather than localized display labels. Rows expose selected state through semantics, and pointer and keyboard activation use the same selection callback.

Visible strings will be added through semantic localization keys in all three catalogs. Dynamic family names remain data and are not translated.

## Risks / Trade-offs

- **Nested dialogs can make Save/Cancel ownership unclear** → The picker returns a draft value immediately; only the outer Settings dialog owns persistence.
- **A saved family may disappear from the installed catalog** → Preserve and label the current value instead of silently clearing it.
- **A future may complete after the picker closes** → The future is owned by the still-mounted settings dialog, while each picker observes it without performing post-dispose state updates.
- **Very long family names can overflow** → Wrap within a bounded label or ellipsize with a tooltip/semantic full name.
- **Search and row controls may not be fully keyboard accessible by default** → Use focusable Material controls, ordered focus traversal, and widget tests for selection and cancellation.
- **Removing the large always-visible hint could make overflow less obvious** → Show a compact overflow cue only when measured scroll extent is positive and retain a permanent scrollbar.
- **Golden fixtures can mask locale or font availability differences** → Inject a deterministic fake catalog and test all supported locales behavior without depending on installed host fonts.

## Migration Plan

No data migration is required. Existing empty-string defaults and named-family values remain compatible. Rollback can restore the previous settings UI without altering persisted settings. Implementation will update UI and localization first, then widget/accessibility tests and golden fixtures, then documentation, followed by analyzer, localization validators, the complete test suite, and a Windows release build.
