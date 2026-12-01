# Tasks

## 1. Agent And Test Boundary

- [x] 1.1 Create root `AGENTS.md` defining the only test repository, canonical test remote, process-scoped ownership rule, pre-authorization for all Codex operations against that exact test pair, fresh consent for production-repository remote writes, and that an invariant may change only through an explicit scoped user request; verify required phrases and paths by a policy test.
- [x] 1.2 Add a test-environment guard that canonicalizes the allowed test repository and remote before integration or destructive work; verify a mismatched path, remote spelling, or production repository is rejected before any mutation.
- [x] 1.3 Align the test repository `origin` URL with `git@github.com:CY68GI/Git_GUI_Expand_Test_Repository.git` and document process-scoped `GIT_CONFIG_*` handling for ownership differences; verify Git works for the exact repository without altering global Git configuration.
- [x] 1.4 Update contributor documentation with test isolation, remote-consent, and explicit-override rules; verify documented commands and examples target only the approved test environment.

## 2. Visual And Git-Native Contract

- [x] 2.1 Extend the shared command or capability registry with visible-entry, preview, unavailable-reason, progress, outcome, and test-identifier metadata; verify unit tests reject a supported capability without a complete visual contract.
- [x] 2.2 Audit every currently supported Git capability against the visible contract and add missing buttons, menus, dialogs, disabled explanations, or progress/result surfaces; verify widget tests locate each capability and unavailable reason through stable semantics.
- [x] 2.3 Create a central non-Git exception registry for copy plumbing, `.git` removal, system integrations, and portable application-data maintenance; verify static checks reject repository filesystem mutations outside registered Git-capable paths.
- [x] 2.4 Add tests proving move, copy, rename, delete, stage, commit, branch, Stash, fetch, pull, push, and remote operations use the approved Git command or registered exception; verify test failures identify the capability and implementation path.
- [x] 2.5 Update architecture, UX, README, and user guides with the visual-first and Git-native rules and the exception list; verify all maintained language variants describe the same boundaries.

## 3. Remote Consent And Danger Acknowledgement

- [x] 3.1 Add plan-scoped remote-write consent that lists every remote, URL or project, branch/ref, operation, and force/history-replacement flag; verify confirmation is impossible when any destination is missing.
- [x] 3.2 Bind approval to a plan revision and expire it after execution, cancellation, failure, or any destination/ref/force change; verify reused or stale approval is rejected before a Git command runs.
- [x] 3.3 Apply fresh consent to Codex-driven pushes and release-asset uploads for the production source repository, while exempting only the exact approved test repository and remote; verify policy tests reject an alternate checkout, remote, or destination that tries to inherit the test exemption.
- [x] 3.4 Add stable hazard identities and fresh per-operation acknowledgement for destructive file, branch, Stash, remote-history, and `.git` lifecycle operations; verify acknowledgements are unchecked by default and cannot be inherited.
- [x] 3.5 Add consent and hazard audit stages with request identity and sanitized destinations; verify detailed-log tests correlate approval, execution or rejection, and never record credentials.
- [x] 3.6 Add regression tests for multi-remote plans, changed plans, reused approvals, canceled confirmations, dangerous operations, and release uploads; verify every bypass attempt stops before mutation.

## 4. Portable Data Boundary

- [x] 4.1 Implement a canonical path guard for software-owned roots, update/version/runtime maintenance, logs, and diagnostics; verify escaping, ambiguous, and repository-overlapping paths are rejected.
- [x] 4.2 Ensure repository-local directories named `userdata`, `versions`, `runtime`, or `updates` are treated only as repository content; verify boundary tests do not redirect application data into them.
- [x] 4.3 Show resolved software-data and managed Git runtime locations in settings or diagnostics and report write failures without repository-local fallback; verify localized widget tests for success and permission-failure states.
- [x] 4.4 Add filesystem tests for versioned installations, clean extraction, maintenance cleanup, managed runtime activation, and path traversal/overlap rejection; verify targets stay under the resolved software root.

## 5. Integration And Release Guardrails

- [x] 5.1 Run `flutter analyze`, the complete Flutter test suite, localization checks, policy tests, and OpenSpec strict validation; verify there are no failures or unregistered invariant exceptions.
- [x] 5.2 Perform a Windows smoke test exclusively against the approved test repository and test remote, using the Codex test-operation exemption without interactive user approval; verify visible file, review, plan, progress, failure, and danger workflows without touching production repositories or removing the application's own safety confirmations.
- [x] 5.3 Update the release checklist to require explicit user consent immediately before each remote push or release-asset upload and to verify test-target isolation before destructive tests; verify the checklist has no standing-approval path.

## Workflow follow-up

- Review the implementation and validation evidence.
- Obtain explicit user approval before any source push or release upload.
- Archive this change only after its implementation, tests, and documentation are complete.
