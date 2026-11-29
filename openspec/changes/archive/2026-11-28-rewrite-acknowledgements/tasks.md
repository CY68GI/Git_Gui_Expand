# Tasks

## 1. Localized About Acknowledgement

- [x] 1.1 Replace the old acknowledgement key with `aboutAcknowledgement`
  in `app_en.arb`, `app_zh.arb`, `app_zh_Hans.arb`, and `app_zh_Hant.arb`,
  using the approved concise text for each locale; verify all four ARB files
  parse and contain the same key with no obsolete key.
- [x] 1.2 Update the Settings → About call site to resolve
  `aboutAcknowledgement`; verify `rg` finds no production reference to the old
  key and `flutter analyze` reports no missing getter.
- [x] 1.3 Run `flutter gen-l10n` and
  `dart run tool/generate_l10n_registry.dart`; verify generated Dart exposes
  `aboutAcknowledgement` in every locale and no longer exposes the old key.
- [x] 1.4 Update the About-page assertion in `test/widget_test.dart` and add
  locale coverage in `test/localization_resources_test.dart` for all three
  contributor names and their independently authored text; verify the targeted
  tests and `flutter test test/localization_script_validator_test.dart` pass.
- [x] 1.5 Verify the longer contributor list remains readable in the existing
  About card at the supported font settings by running
  `flutter test test/widget_test.dart --plain-name "settings page exposes all sections and attribution"`
  and checking for layout exceptions or clipped acknowledgement text.

## 2. Documentation Acknowledgements

- [x] 2.1 Replace the acknowledgement sections in `README.md`,
  `README.zh-CN.md`, and `README.zh-TW.md` with the approved full copy for
  their languages; verify each file names DeepSeek, ChatGPT Codex, and
  OpenSpec and distinguishes AI development from OpenSpec process support.
- [x] 2.2 Apply the same approved full copy to `docs/USER_GUIDE.md`,
  `docs/USER_GUIDE.zh-CN.md`, and `docs/USER_GUIDE.zh-TW.md`; verify the guide
  acknowledgement headings and Markdown render without raw control syntax.
- [x] 2.3 Add `test/project_acknowledgements_test.dart` to compare the
  normalized acknowledgement blocks in each readme and guide with the approved
  locale copy and reject the obsolete two-party sentence; verify the new test
  passes.
- [x] 2.4 Run `flutter test test/bundled_guide_assets_test.dart` and verify all
  revised guides still parse and lay out in every supported locale, theme, and
  font size.

## 3. Integration Verification

- [x] 3.1 Run `dart format` on changed Dart files, `flutter analyze`, the
  localization resource tests, the new acknowledgement test, and the complete
  `flutter test` suite; verify every command exits successfully.
- [x] 3.2 Run `openspec validate "rewrite-acknowledgements" --type change --strict`;
  verify the change remains valid and all specification scenarios are covered
  by the implementation checks.
- [x] 3.3 Review the final diff for contributor capitalization, language
  isolation, unrelated file changes, and accidental version or release updates;
  verify only the planned acknowledgement surfaces and their tests changed.

## Workflow follow-up

- Do not implement, commit, build, or upload a release during the propose
  workflow. Begin apply only after the user explicitly requests it.
- After implementation review, archive this change only when the user requests
  the archive workflow.
