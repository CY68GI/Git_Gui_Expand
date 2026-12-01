# Release Checklist

This checklist applies to source pushes, tags, remote-history changes, and
Release asset uploads for the production `Git_Gui_Expand` repository. A general
request to clean up, finish work, or upload a release is not remote-write
consent.

## 1. Verify the worktree

- [ ] Review the exact staged and unstaged changes; do not mix unrelated plans.
- [ ] Run analyzer, the complete test suite, localization checks, policy tests,
  and OpenSpec strict validation.
- [ ] Confirm the build output and release notes belong to the version being
  released.

## 2. Verify test-target isolation

- [ ] Before any destructive or integration test, resolve the repository path and
  read `origin`.
- [ ] Confirm the exact path is
  `C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_GUI_Expand_Test_Repository`.
- [ ] Confirm the exact remote is
  `git@github.com:CY68GI/Git_GUI_Expand_Test_Repository.git`.
- [ ] Stop if either identity differs. A copied checkout, alternate remote,
  symlink, redirected URL, or lookalike path does not inherit test permission.

## 3. Gate each production remote write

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

## 4. Publish and verify

- [ ] Push source only after its gate is approved.
- [ ] Create the release tag only after its gate is approved.
- [ ] Upload assets only after the asset-upload gate is approved.
- [ ] Verify GitHub and Gitee source refs and Release assets independently.
- [ ] Record any skipped step or failure; do not infer approval from silence.

## 5. Gitee attachment retention

- [ ] Publish the standard package, PortableGit package, and runtime package to
  GitHub; GitHub is the complete binary archive.
- [ ] Upload only the standard Windows package to Gitee.
- [ ] Keep the standard packages for the current release and the immediately
  previous semantic version; remove other Gitee Release attachments.
- [ ] Never upload PortableGit or independent runtime packages to Gitee while
  the repository-wide attachment quota is 1 GB.
- [ ] Keep the Gitee standard package byte-identical to the GitHub asset with
  the same tag and filename so updater SHA-256 verification succeeds.
- [ ] Run `tool/prune_gitee_release_assets.ps1 -Tag <tag>` after every Gitee
  upload and verify that only the two retained standard assets remain.

There is no standing-approval path in this checklist. Every production remote
push and every Release asset upload requires fresh consent for that specific
operation.
