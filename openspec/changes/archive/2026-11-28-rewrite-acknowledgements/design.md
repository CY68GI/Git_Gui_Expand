# Design

## Context

See `proposal.md` for motivation and
`specs/project-acknowledgements/spec.md` for required behavior.

The About page currently resolves
`thanksToDeepseekAiAndChatgptCodexForCreatingAndImprovingThisProject` from
four ARB catalogs. Generated localization files and a generated key registry
are checked in, so changing an ARB requires both Flutter localization
generation and the project registry generator.

The READMEs and bundled guides are independent Markdown files. They already
have language-specific acknowledgement sections, but each currently repeats
the outdated two-party wording. There is no existing runtime loader that can
share their prose with the About page.

## Goals / Non-Goals

**Goals:**

- Use one approved full acknowledgement per language for both documentation
  surfaces.
- Use one approved concise acknowledgement per language on Settings → About.
- Keep English, Simplified Chinese, and Traditional Chinese text
  independently authored and registered through the existing localization
  pipeline.
- Add regression coverage for the contributor names, role distinction, and
  cross-document consistency.

**Non-Goals:**

- Do not change the About page layout, localization framework, settings data,
  application version, changelog, release metadata, or installation layout.
- Do not make README content a runtime asset or make the About page render
  document Markdown.
- Do not add contributor logos, external links, or new services.

## Decisions

### Replace the source-sentence-style About key with a semantic key

Use `aboutAcknowledgement` in each ARB and update
`settings_dialog.dart` to resolve that key. Remove the old
`thanksToDeepseekAiAndChatgptCodexForCreatingAndImprovingThisProject` key and
its generated members.

The old identifier names only two contributors and is not a durable semantic
label. Keeping it while inserting a third contributor would make the code
misleading. A generic `aboutAcknowledgement` key can remain stable if the
wording changes again.

Alternatives considered:

- Change only the old key's values: smallest code diff, but preserves an
  inaccurate identifier indefinitely.
- Add a separate key for every contributor: unnecessarily complicates a
  sentence that must read naturally in each language.

### Keep full documentation copy in Markdown, with a consistency test

Update the three READMEs and three guides with the approved full copy. Keep
this prose directly in each Markdown file because the READMEs must remain
readable on GitHub and Gitee without the Flutter application.

Add a focused documentation regression test that reads the six files and
asserts the expected full copy for each language. This prevents one readme or
guide from retaining the obsolete two-party text while the others are updated.

Alternatives considered:

- Generate the files from a single shared template: reduces duplication but
  adds build machinery for six small content blocks and makes ordinary
  documentation edits dependent on code generation.
- Rely on manual review only: simpler initially, but allows the exact drift
  this change is intended to remove.

### Keep the About text concise and independently localized

Set the short About copy directly in all four ARB catalogs. English is the
template catalog; `app_zh.arb`, `app_zh_Hans.arb`, and `app_zh_Hant.arb` each
receive their own confirmed text rather than runtime conversion from another
Chinese catalog.

After editing the catalogs, regenerate Flutter localization output and the
registry with the existing generators. Update the existing Settings widget
test to assert the revised Simplified Chinese copy, and add locale-focused
coverage that verifies all contributor names appear in the three About
translations.

The concise wording avoids the longer full documentation paragraph and reduces
the chance of clipping in the existing About card at supported font sizes.

Alternatives considered:

- Reuse the full documentation paragraph on About: maximizes literal
  consistency but risks unnecessary layout pressure and is too formal for the
  compact card.
- Localize only label fragments and concatenate contributor names in code:
  produces awkward grammar and violates the catalog's independently authored
  sentence model.

### Treat author and workflow contributions as separate claims

DeepSeek and ChatGPT Codex remain the acknowledged AI collaborators for
concept exploration, implementation, testing, documentation, and iteration.
OpenSpec is acknowledged for structured requirement exploration, change
planning, specification synchronization, review, and archival. The copy does
not describe OpenSpec as code author.

This distinction is implemented in wording only; it adds no product
integration or dependency on OpenSpec at runtime.

## Risks / Trade-offs

- **Copy drift between ARBs, generated Dart, READMEs, and guides** → Use the
  approved final copy verbatim, regenerate generated files, and add
  locale/document consistency tests.
- **Traditional or Simplified forms leak into the wrong Chinese catalog** →
  Author each catalog independently and rely on the existing localization
  script-quality gate plus explicit locale tests.
- **The revised About copy wraps differently at small window or font sizes** →
  Keep About copy deliberately short and retain the existing widget layout;
  verify the About page in its current settings widget test.
- **A broad documentation test becomes brittle on harmless formatting edits** →
  Compare meaningful acknowledgement lines or normalized paragraph text rather
  than entire Markdown files.

## Migration Plan

1. Update the four ARB catalogs and switch the About call site to the semantic
   key.
2. Regenerate Flutter localization files and the registry.
3. Update all README and guide acknowledgements.
4. Update and add regression tests.
5. Run localization validation, analysis, targeted tests, and the complete
   test suite.

No persisted data migration is required. Rollback consists of reverting the
copy/key changes and regenerating localization outputs; user settings and
repository data are unaffected.
