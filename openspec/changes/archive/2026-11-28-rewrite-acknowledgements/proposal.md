# Proposal

## Why

The current acknowledgement credits only DeepSeek AI and ChatGPT Codex as a
two-party collaboration, so it no longer accurately describes how the project
is developed and omits the structured workflow now used to explore, plan,
review, and archive changes. The acknowledgement should distinguish the AI
development collaboration from the process support provided by OpenSpec and
present one consistent, independently authored message in every supported
language.

## What Changes

- Replace the acknowledgement in all three READMEs with the full two-sentence
  copy that credits DeepSeek and ChatGPT Codex for ideation, implementation,
  testing, documentation, and ongoing iteration, then credits OpenSpec for
  structured requirement, change, specification, review, and archival support.
- Replace the acknowledgement in all three bundled user guides with the same
  full copy.
- Replace the short acknowledgement shown on Settings → About with a concise
  version that remains suitable for the page while naming DeepSeek, ChatGPT
  Codex, and OpenSpec.
- Add independent English, Simplified Chinese, and Traditional Chinese
  resources for the About copy and regenerate the existing localization
  outputs.
- Update the About-page widget assertion so it verifies the revised copy.
- Preserve the existing application behavior, settings, localization
  architecture, version, and release process.

## Capabilities

### New Capabilities

- `project-acknowledgements`: Defines the visible acknowledgement of AI
  development collaboration and OpenSpec's process contribution across the
  About page, READMEs, and bundled guides, with accurate and independent text
  in every supported language.

### Modified Capabilities

None.

## Impact

- Settings copy:
  - `lib/l10n/app_en.arb`
  - `lib/l10n/app_zh.arb`
  - `lib/l10n/app_zh_Hans.arb`
  - `lib/l10n/app_zh_Hant.arb`
  - generated files under `lib/l10n/`
  - `lib/features/dialogs/settings_dialog.dart`
  - `test/widget_test.dart`
- Documentation:
  - `README.md`
  - `README.zh-CN.md`
  - `README.zh-TW.md`
  - `docs/USER_GUIDE.md`
  - `docs/USER_GUIDE.zh-CN.md`
  - `docs/USER_GUIDE.zh-TW.md`
- No new runtime dependency, data migration, command behavior, or
  platform-specific code is required.
