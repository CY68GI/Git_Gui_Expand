# Proposal

## Why

The repository currently shows only file status codes, so users must commit
without seeing what changed and cannot visually understand the path from the
working tree through the index to a commit and remote. This first increment
establishes a safe, read-only Git review foundation that later staging,
history, recovery, branch, and conflict changes can extend.

## What Changes

- Add a read-only review surface for text-file changes in the working tree,
  index, and combined `HEAD` comparison.
- Show the active Git state explicitly as Working Tree, Index, Local Branch,
  and Remote, including file counts, staged state, ahead/behind information,
  and the current branch when available.
- Render unified diffs with file headers, hunk headers, old/new line numbers,
  add/delete/context styling, and safe horizontal scrolling.
- Represent untracked text files as additions and identify binary or
  excessively large changes without trying to render unusable content.
- Open review from the existing change list and provide empty, loading,
  unavailable, and Git-error states.
- Make the review area responsive: a resizable dock for wide windows and a
  full-screen surface for constrained windows, with keyboard navigation,
  theme/font-size compatibility, and localized labels.
- Treat the work as read-only. This change MUST NOT stage, unstage, discard,
  commit, or otherwise mutate a repository.
- Keep delivery incremental: file-level staging, hunk staging, commit options,
  history and branch graph, recovery, branches/upstreams/tags, conflicts, and
  integration operations will each be planned as separate OpenSpec changes and
  archived before the next one starts.

## Capabilities

### New Capabilities

- `git-change-review`: Provides a visual, read-only representation of changed
  files, Git state progression, and text diffs so users can inspect repository
  changes before performing another Git operation.

### Modified Capabilities

None.

## Impact

- Core:
  - add read-only diff models and Git command handling;
  - expose review state through the repository controller.
- UI:
  - add a review workspace or resizable review panel reachable from the
    existing change list;
  - integrate with the current project workspace without changing file
    mutation behavior.
- Localization and documentation:
  - add semantic English, Simplified Chinese, and Traditional Chinese keys;
  - update README and user guides with the review workflow and current scope.
- Tests:
  - cover diff command selection, parsing, untracked/binary/large files,
    error states, localization, keyboard behavior, responsive layout, and
    light/dark themes.
- No new package is required for this increment unless implementation
  investigation proves the existing Dart/Flutter tooling cannot parse the
  bounded unified-diff format safely.
