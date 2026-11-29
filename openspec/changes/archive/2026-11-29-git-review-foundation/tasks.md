# Tasks

## 1. Read-Only Diff Data

- [x] 1.1 Add review scope, file-diff, hunk, line, binary, and size-limit models
  under `lib/core/models`; verify model tests cover additions, deletions,
  context, malformed line kinds, and explicit unavailable reasons.
- [x] 1.2 Implement a pure Dart unified-diff parser with deterministic fixtures
  for new, modified, deleted, renamed, multi-hunk, binary, no-newline, quoted
  path, and malformed output; verify `flutter test test/git_diff_parser_test.dart`
  passes.
- [x] 1.3 Add read-only GitService methods for unstaged, staged, combined, and
  untracked file diffs using non-interactive Git with external diff, textconv,
  and color disabled and paths after an option terminator; verify temporary-repo
  tests including a path beginning with `-` and hostile repository diff config.
- [x] 1.4 Add numstat/filesystem preflight for binary and large changes before
  patch capture; verify tests cover binary detection, byte/line limits, deleted
  files, and the localized summary returned instead of oversized content.
- [x] 1.5 Verify diff loading never invokes a mutating Git command by scanning
  the review command construction and running the service tests against a
  fixture whose worktree and index fingerprint remain unchanged.

## 2. Review State and Git Visualization

- [x] 2.1 Add a feature-local review controller that owns scope, selected path,
  loading/error state, parsed document, and request generation; verify a newer
  request causes an older asynchronous result to be discarded.
- [x] 2.2 Build the Working Tree -> Index -> Local Branch -> Remote visual state
  chain from existing status and sync state; verify staged/unstaged counts,
  upstream ahead/behind, missing upstream, unborn branch, and detached HEAD
  tests.
- [x] 2.3 Add status badges and text equivalents for changed files using
  accessible labels independent of color; verify widget and semantics tests
  distinguish added, modified, deleted, renamed, copied, and conflicting states.

## 3. Review Interface

- [x] 3.1 Add the review scope selector and changed-file list with keyboard
  selection, loading, empty, unavailable, and Git-error states; verify panel
  widget tests for each state and stale-content removal during scope changes.
- [x] 3.2 Add the unified diff pane with file context, hunk headers, old/new
  line numbers, semantic line prefixes, monospace fallback fonts, selectable
  text, horizontal scrolling, and explicit binary/limit notices; verify widget
  tests cover multi-hunk and special-file rendering.
- [x] 3.3 Integrate an entry point from the existing change list and implement
  the wide-window resizable bottom review dock plus constrained-window
  full-screen surface; verify open, resize, collapse, close, and return-to-files
  behavior without changing explorer or plan state.
- [x] 3.4 Add semantic localization keys for all review labels and states in
  English, Simplified Chinese, and Traditional Chinese, regenerate localization
  files and the registry, and verify localization/source-quality tests pass.
- [x] 3.5 Update English, Simplified Chinese, and Traditional Chinese README,
  user guides, and changelog for the read-only review workflow; verify Markdown
  guide parsing/layout tests and document that staging, commit changes, history,
  and other increments remain out of scope.
- [x] 3.6 Add keyboard navigation for scope, file selection, diff scrolling,
  and closing, with focus indicators and semantic descriptions; verify keyboard
  and accessibility widget tests.

## 4. Integration Verification

- [x] 4.1 Add light/dark and 90%/100%/110% font-size layout tests for the dock,
  full-screen surface, long paths, long branch names, wide lines, and empty
  states; verify no overflow or inaccessible controls.
- [x] 4.2 Run `dart format` on changed Dart files, `flutter analyze`, all
  localization tests, the new parser/service/controller/widget tests, and the
  complete `flutter test` suite; verify all commands succeed.
- [x] 4.3 Run `openspec validate "git-review-foundation" --type change --strict`
  and review the final diff for accidental Git mutations, dependency changes,
  version changes, or features deferred to later increments.

## Workflow follow-up

- After implementation and review, commit the source changes and complete the
  release process required for this independent increment.
- Upload the source and release assets to GitHub and Gitee as requested for
  releases, then archive this OpenSpec change.
- Start a separate OpenSpec change for file-level staging only after
  `git-review-foundation` is archived and verified.
- Do not combine the later hunk staging, history, recovery, branch/tag,
  conflict, or advanced repository-tool increments into this change.
