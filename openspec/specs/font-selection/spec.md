# font-selection Specification

## Purpose

Keeps application typography selection compact and searchable while supporting large installed-font catalogs and preserving safe font preview, sizing, accessibility, and settings semantics.

## Requirements

### Requirement: Font settings keep system families behind one entry

The font settings page SHALL show the bundled font choices without listing every installed system font inline. It MUST provide one system-font entry that identifies whether the draft uses the operating-system default or a named system family.

#### Scenario: Open font settings with many installed families

- **WHEN** the font settings page is opened on a device with many installed system font families
- **THEN** the page shows the bundled choices and one system-font entry instead of an inline list of all installed families
- **THEN** the font preview and font-size controls remain visible or are substantially closer to the top of the scrollable page
- **THEN** if the compact page still overflows, a visible localized overflow cue and scrollbar identify additional content below

#### Scenario: Inspect the current system selection

- **WHEN** the draft uses the operating-system default
- **THEN** the system-font entry identifies the automatic system-default mode
- **WHEN** the draft uses a named system family
- **THEN** the system-font entry displays that family name

### Requirement: The system-font picker is searchable

The system-font entry SHALL open a dedicated picker with a search field above a scrollable result list. Search MUST filter installed font-family names without obscuring the current selection, and the system-default option MUST remain available.

#### Scenario: Search for an installed family

- **WHEN** the user types part of an installed family name
- **THEN** the result list shows matching families using case-insensitive matching
- **THEN** the result count and current selection remain consistent with the visible results

#### Scenario: Clear the search

- **WHEN** the user activates the clear-search action
- **THEN** the search text is removed and the complete available result set returns

#### Scenario: No family matches

- **WHEN** no installed family matches the search text
- **THEN** the picker displays a localized no-match state and still reports the automatic system-default option

### Requirement: Picker selection and cancellation are explicit

Selecting a family in the picker SHALL return that choice to the font-settings draft and close the picker. Closing or cancelling the picker without choosing SHALL leave the draft unchanged. The existing settings-level save and cancel actions SHALL continue to determine whether the draft is persisted.

#### Scenario: Choose a named system family

- **WHEN** the user activates a named family in the picker
- **THEN** the picker closes and the font-settings draft uses that family
- **THEN** the main font preview updates before settings are saved

#### Scenario: Choose the automatic default

- **WHEN** the user activates the system-default option
- **THEN** the picker closes and the draft records the automatic system-default mode rather than a named family

#### Scenario: Cancel the picker

- **WHEN** the user closes or cancels the system-font picker without choosing an option
- **THEN** the font-settings draft remains unchanged

### Requirement: Large font catalogs are handled safely

Opening the font settings page SHALL NOT enumerate the installed-font catalog until the system-font picker is first requested. The picker MUST show progress while loading, remain scrollable for large catalogs, and preserve a saved selected family even when that family is not present in the current filtered result set.

#### Scenario: First open of the picker

- **WHEN** the user opens the system-font picker for the first time
- **THEN** a localized loading state is visible until the installed catalog is available

#### Scenario: Reopen the picker

- **WHEN** the user closes and reopens the system-font picker during the same settings session
- **THEN** the already loaded catalog is reused without discarding the current draft selection

#### Scenario: Saved family is missing from search results

- **WHEN** the current draft references a family that is absent from the active filtered results
- **THEN** the picker preserves and identifies the current selection so the user can distinguish it from a discarded value

### Requirement: The picker is accessible and localized

The font page and picker SHALL expose localized labels, stable control identities, keyboard-operable search and selection, visible focus, and screen-reader state for the current selection, loading, results, and no-match conditions. Visible text MUST use complete English, Simplified Chinese, and Traditional Chinese resources.

#### Scenario: Navigate by keyboard

- **WHEN** the picker is open and the user navigates with the keyboard
- **THEN** focus can reach the search field, system-default option, available font results, and cancel or close action
- **THEN** the activated result exposes its selected state and returns through the same selection path as pointer activation

#### Scenario: Switch languages

- **WHEN** the active language changes between supported locales
- **THEN** picker titles, hints, counts, states, actions, and accessibility labels use the active locale without containing another supported language

#### Scenario: Supported layout and font scale

- **WHEN** the font page and picker render in light or dark appearance at every supported font-size setting and a standard desktop window size
- **THEN** search, results, selected state, preview, and actions remain visible or scrollable without clipping essential controls
