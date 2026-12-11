# Release Checklist

This checklist applies to source pushes, tags, remote-history changes, and
Release asset uploads for the production `Git_Gui_Expand` repository. A general
request to clean up, finish work, or upload a release is not remote-write
consent.

## 1. Verify the worktree

- [ ] Review the exact staged and unstaged changes; do not mix unrelated plans.
- [ ] Confirm the validation and build use native hosts:
  [Development Environments](DEVELOPMENT_ENVIRONMENTS.md). Do not use Windows
  cross-compilation from Linux, Wine as a release builder, or a production
  release flow from WSL.
- [ ] Confirm the Linux and Windows checkouts use separate `.dart_tool`,
  `build`, and package caches.
- [ ] Run analyzer, the complete native test suite, localization checks, policy
  tests, workflow contract tests, and OpenSpec strict validation on each
  affected host.
- [ ] Confirm the Linux CI job passes localization validation, analyzer,
  shared/Linux tagged tests, `flutter build linux --release`, and DEB creation
  when validating a release candidate.
- [ ] Confirm the Windows CI job passes localization validation, analyzer,
  shared/Windows tagged tests, and `flutter build windows --release`.
- [ ] Confirm ordinary validation workflows have read-only repository
  permissions and do not publish a Release. Do not require a tag, PortableGit
  publication, or Gitee secrets for pull-request validation.
- [ ] Confirm the build output and release notes belong to the version being
  released.

## 2. Complete native-platform acceptance

- [ ] Complete sections 1 through 7 of the
  [Windows acceptance checklist](WINDOWS_ACCEPTANCE_CHECKLIST.md) on Windows 10
  or Windows 11 against the exact candidate artifacts.
- [ ] Record the tester, operating-system build, candidate tag and commit,
  package SHA-256 values, every failure, every accepted risk, and any deferred
  candidate-on-public-release check.
- [ ] Do not create the release tag or upload assets while required
  pre-publication acceptance remains incomplete.

Complete the [Linux DEB acceptance checklist](LINUX_DEB_ACCEPTANCE_CHECKLIST.md)
for the candidate DEB. Verify installation, desktop launch, XDG data storage,
system folder selection, `xdg-open`, upgrade, and removal.

## 3. Verify test-target isolation

- [ ] Before any destructive or integration test, resolve the repository path and
  read `origin`.
- [ ] Confirm the exact path is
  `C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_GUI_Expand_Test_Repository`.
- [ ] Confirm the exact remote is
  `git@github.com:CY68GI/Git_GUI_Expand_Test_Repository.git`.
- [ ] Stop if either identity differs. A copied checkout, alternate remote,
  symlink, redirected URL, or lookalike path does not inherit test permission.

## 4. Gate each production remote write

- [ ] Immediately before a source push, obtain a current explicit user approval
  naming the production repository, branch/ref, remote(s), and force behavior.
- [ ] Record and display the approved destinations before writing.
- [ ] Stop if any repository, remote, ref, or force setting changes after
  approval.
- [ ] Immediately before uploading or replacing any Release asset, obtain a new
  current explicit user approval naming the release tag and destination.
- [ ] Do not reuse source-push approval for a tag, Release creation, Release
  asset upload, or later repository change.
- [ ] Stop if the target repository, tag, asset, or hosting destination changes.

## 5. Publish and verify

- [ ] Push source only after its gate is approved.
- [ ] Create the release tag only after its gate is approved.
- [ ] Upload assets only after the asset-upload gate is approved.
- [ ] Complete section 8 of the Windows acceptance checklist against the
  published candidate before announcing or declaring the release complete.
- [ ] Verify GitHub and Gitee source refs and Release assets independently.
- [ ] Record any skipped step or failure; do not infer approval from silence.

## 6. Gitee attachment retention

- [ ] Publish the standard Windows package, PortableGit package, runtime package,
  and AMD64 Linux DEB to GitHub; GitHub is the complete binary archive.
- [ ] Upload the standard Windows package and Linux DEB to Gitee.
- [ ] Keep the Windows standard package and Linux DEB for the current release and
  the immediately previous semantic version; remove other Gitee Release
  attachments.
- [ ] Never upload PortableGit or independent runtime packages to Gitee while
  the repository-wide attachment quota is 1 GB.
- [ ] Keep the Gitee Windows standard package byte-identical to the GitHub asset
  with the same tag and filename so updater SHA-256 verification succeeds.
- [ ] Run `tool/prune_gitee_release_assets.ps1 -Tag <tag>` after every Gitee
  upload and verify that only the retained Windows and Linux assets remain.

There is no standing-approval path in this checklist. Every production remote
push and every Release asset upload requires fresh consent for that specific
operation.
