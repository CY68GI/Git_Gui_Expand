# Design

## Context

See `proposal.md` for motivation and
`specs/git-change-review/spec.md` for the behavior contract.

The current repository already provides `git status`, staged/unstaged status
codes, branch synchronization state, and a change list inside
`CommitPanel`. Those services return only file metadata; no Git diff is read or
rendered. The project has no diff parser, syntax-highlighting dependency, or
review controller.

The current project workspace places two file explorers above a fixed-height
commit panel. Repository operations are serialized by `RepositoryController`,
and Git is always launched without a shell through the existing runtime
manager. New review data must reuse that execution path and must not bypass its
logging or bundled-Git handling.

## Goals / Non-Goals

**Goals:**

- Add a bounded, read-only review pipeline from Git command to structured
  display model to responsive Flutter interface.
- Establish a reusable visual Git state chain for later staging, history,
  recovery, and integration increments.
- Keep diff rendering deterministic across repository configuration, Windows
  paths, themes, locales, and supported font sizes.
- Keep this increment independently implementable, releasable, testable, and
  archivable.

**Non-Goals:**

- No staging, hunk selection, discard, commit, history, branch, remote, or
  conflict mutation.
- No side-by-side diff editor in this increment; unified diff rendering is the
  required visual foundation.
- No full syntax highlighting by programming language. Semantic line coloring
  and monospace rendering are sufficient for this increment.
- No editing of diff text or repository files.
- No persistence of review panel dimensions or selected files across sessions.

## Decisions

### Introduce a dedicated review model and parser

Add immutable models for review scope, selected file diff, hunks, and lines.
Parse Git's ordinary unified-diff output into these models. Keep the parser
independent of Flutter widgets so it can be tested with deterministic fixtures.

The parser will recognize file metadata, `@@` hunk ranges, additions, deletions,
context lines, no-newline markers, binary notices, and malformed records. It
will not interpret language syntax.

Alternatives considered:

- Render raw Git output in a `SelectableText`: quick, but cannot provide stable
  line numbers, semantic colors, hunk navigation, or safe large-file handling.
- Add a third-party diff viewer immediately: fewer parsing decisions, but adds
  a dependency and an unfamiliar widget contract before the required minimal
  behavior is established.

### Request diffs through deterministic non-interactive Git commands

Use the existing `GitService` process runner and add read-only methods for:

```text
Unstaged: git diff --no-ext-diff --no-textconv --no-color -- path
Staged:   git diff --cached --no-ext-diff --no-textconv --no-color -- path
Combined: git diff HEAD --no-ext-diff --no-textconv --no-color -- path
```

Paths are validated repository-relative paths and are always placed after an
option terminator. Untracked files use Git's no-index comparison against
`/dev/null`, which is supported by Git for Windows and Unix-like systems.

Repository-configured external diff drivers and text-conversion filters are
disabled so review data is stable and does not execute arbitrary helper
programs. The existing no-shell process invocation remains in force.

Alternative considered:

- Let repository configuration choose diff drivers: may improve specialized
  formats, but makes output unpredictable, can execute external programs, and
  cannot be parsed consistently.

### Preflight file scope before capturing full patch text

Use Git `--numstat` output and filesystem size metadata to classify binary
files and estimate text-diff size before requesting the full patch. The initial
limits are centrally defined constants, for example 2 MiB of UTF-8 patch text
or 5,000 logical diff lines. A change over either limit is replaced by a
localized summary and explicit limit reason.

This protects the Flutter isolate and avoids building tens of thousands of
line widgets for one file. Limits can become configurable in a later change
without altering the review contract.

Alternative considered:

- Always capture and render the complete diff: simpler initially, but one
  generated or vendored file can freeze the desktop UI.

### Keep Git execution in GitService and UI state in a review controller

`GitService` remains responsible for command execution and raw result logging.
`RepositoryController` exposes a read-only operation for loading review data.
A feature-local `GitReviewController` owns the selected scope, selected path,
load generation, loading/error state, and parsed document.

Every mode or file change increments a request generation. Results from an
older request are discarded, so rapid selection cannot display a stale diff.
The review controller never queues an operation plan because this increment
does not mutate repository state.

Alternatives considered:

- Put all review state into `RepositoryController`: less plumbing, but further
  grows an already broad controller and makes later history review harder to
  reuse.
- Let the widget call Git directly: avoids controller state, but bypasses the
  established runtime, logging, and test seams.

### Use a dedicated visual review surface inside the file workspace

Add a `GitReviewPanel` feature with:

- a state chain header for Working Tree, Index, Local Branch, and Remote;
- a scope selector implemented as a Flutter-idiomatic segmented control;
- a changed-file list with status badges and text labels;
- a unified diff pane with sticky file/hunk context where practical;
- explicit loading, empty, binary, limit, unavailable, and Git-error states.

Opening review keeps the existing left/right explorers visible. Wide windows
use a resizable bottom dock with a drag handle and bounded height. Constrained
windows open the same content as a full-screen surface. The existing commit
panel remains available, and review can be closed without changing selection
or repository state.

The interface uses `LayoutBuilder`, flexible layout, keyboard focus, and
semantic labels rather than fixed widths that would break under font scaling.
No top-level navigation redesign is required for this increment.

Alternative considered:

- Replace the commit panel permanently with a review panel: saves space, but
  removes the current commit workflow before the next increment implements
  staged review and commit changes.

### Make status cues independent of color

Working tree/index counts, file badges, line prefixes, and hunk changes use
text or icons in addition to color. Diff lines use a monospace fallback chain
consistent with the Markdown code renderer. Theme colors provide backgrounds
and contrast, but screen-reader semantics announce added, deleted, context,
and hunk boundaries.

Alternative considered:

- Use only green/red backgrounds: visually familiar but inaccessible to
  color-blind users and insufficient at different font sizes.

## Risks / Trade-offs

- **Unified-diff parsing breaks for uncommon output** → Parse only the bounded
  review command format, cover rename/delete/add/no-newline/binary fixtures,
  and fail closed with localized diagnostics rather than misclassifying lines.
- **A repository config or alias changes output** → Disable external diff and
  textconv, pass explicit options, and test with hostile local configuration.
- **Untracked-file handling differs by platform** → Use Git's `/dev/null`
  comparison and cover the Windows runtime path; fall back to a localized
  unavailable state if Git rejects the comparison.
- **The dock crowds the explorers** → Enforce minimum/maximum heights, allow
  collapse, and switch to a full-screen surface when layout constraints are
  insufficient.
- **Large diff output consumes memory before post-processing** → Use numstat
  and file-size preflight, plus a final byte/line guard.
- **First increment introduces a visual surface without mutations** → Keep the
  scope explicitly read-only and defer file/hunk staging to separate changes,
  avoiding partially implemented mutation flows.

## Migration Plan

1. Add review models, parser, and read-only GitService methods.
2. Add controller state and focused service/widget tests.
3. Add the review surface without changing existing file or commit behavior.
4. Add localization, documentation, themes/font-size coverage, and visual
   regression tests.
5. Release and archive this change independently.
6. Start the next OpenSpec change for file-level staging only after this change
   is archived.

No persisted settings or repository data need migration. Rollback removes the
review entry point and leaves all existing Git workflows unchanged.

## Open Questions

None for this increment. Side-by-side diff, syntax highlighting, file staging,
and hunk staging are deliberately deferred to later independently archived
changes.
