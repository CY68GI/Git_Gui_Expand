# Windows Acceptance Checklist

This checklist is the mandatory interactive acceptance gate for a Windows
release candidate. It covers native Windows shell behavior that Linux, WSL,
and automated Flutter tests cannot prove. Complete it on Windows 10 or Windows
11 x64, on a physical machine or VM, against the exact candidate revision and
artifacts.

Sections 1 through 7 are the pre-publication gate. Section 8 verifies the
published candidate and must be completed before the release is announced or
declared complete.

Windows CI remains required for compilation, shared and Windows-only tests,
analysis, and a non-publishing build smoke check. A green Windows or Linux CI
run does not replace this checklist.

This checklist does not authorize a production source push, tag, Release, or
asset upload. Follow [Release Checklist](RELEASE_CHECKLIST.md) and obtain fresh
consent for every production remote write.

## Evidence

Record the following before testing:

| Field | Value |
| --- | --- |
| Candidate tag and full commit | |
| Tester and date | |
| Windows edition, version, and build | |
| Standard package and SHA-256 | |
| PortableGit package and SHA-256 | |
| PortableGit runtime package and SHA-256 | |

Published releases do not use `.sha256` sidecar assets. The updater reads the
trusted digest from GitHub Release asset metadata. Local SHA-256 values recorded
here are acceptance evidence, not additional release assets.

## 1. Automated Windows preflight

- [ ] The validation workflow for the candidate commit passed its Windows
  analysis, shared tests, Windows-only tests, and Windows build smoke check.
- [ ] If the candidate was built locally, run:

  ```powershell
  flutter pub get
  flutter gen-l10n
  dart run tool/generate_l10n_registry.dart
  dart run tool/validate_localizations.dart --arb-dir lib/l10n --report build/l10n_untranslated.json
  dart run tool/validate_localization_scripts.dart lib/l10n
  dart run tool/validate_localization_source.dart
  flutter analyze
  pwsh -File tool/test_windows.ps1
  flutter build windows --release
  ```

- [ ] Record any relevant test tag or environment exception. Do not treat an
  implicit test skip as a pass.

## 2. Build and inspect release packages

Use disposable installation directories beneath the current user's temporary
directory, not `Program Files` and not a repository worktree. The software
directory must be writable because settings, logs, managed Git, and update data
live under it.

If packaging locally, run:

```powershell
.\tool\fetch_portablegit_runtime.ps1 -OutputDirectory build\portablegit-runtime
.\tool\package_windows_release.ps1 -Tag v<version>
```

Verify all three outputs:

- `dist\Git_Gui_Expand-v<version>-windows-x64.zip`
- `dist\Git_Gui_Expand-v<version>-windows-x64-PortableGit.zip`
- `dist\PortableGit-<runtime-version>-64-bit-runtime.zip`

- [ ] The standard package contains `GitGuiExpandLauncher.exe`,
  `current-version.txt`, and `versions\<version>\` with the application binary,
  `data\app.so`, `version.json`, and the maintenance Launcher.
- [ ] `current-version.txt` and `versions\<version>\version.json` identify the
  candidate version and tag.
- [ ] The standard package contains no managed `runtime\git\` directory and
  contains no pre-existing `userdata\`.
- [ ] The PortableGit package contains the same application layout plus
  `runtime\git\current.json` and
  `runtime\git\versions\PortableGit-<runtime-version>-64-bit\`.
- [ ] The PortableGit runtime contains `cmd\git.exe`, `usr\`, `mingw64\` or
  `ucrt64\`, `git-runtime.json`, and both Git and PortableGit license notices.
- [ ] The independent runtime ZIP contains the same complete runtime payload
  and no application version directories.
- [ ] No `.sha256` sidecar asset is expected or uploaded.
- [ ] Extract the standard and PortableGit packages into separate empty
  directories and verify each archive extracts without path or permission
  errors.

## 3. Native folder and File Explorer integration

Use the exact canonical functional-test repository:

```text
C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_GUI_Expand_Test_Repository
```

This checklist performs read-only repository acceptance. Before any additional
step that mutates a repository, resolve the path and verify `origin` is exactly
`git@github.com:CY68GI/Git_GUI_Expand_Test_Repository.git`. Stop if either
identity differs. Never use the production repository as a test target.

- [ ] Start the extracted package through `GitGuiExpandLauncher.exe`.
- [ ] Click **Open Git repository**. A native Windows **Open** dialog appears;
  it is not an unrelated custom folder browser.
- [ ] Cancel the dialog. No repository opens, no error dialog remains, and the
  application continues normally.
- [ ] Reopen the picker, select the canonical test repository root, and verify
  that the project opens with its Git status and file panes.
- [ ] Click **Project folder**. File Explorer opens at the same repository root.
- [ ] Right-click an existing file, choose **Show in File Explorer**, and verify
  that Explorer opens the containing folder with that exact file selected.
- [ ] Right-click the same file, choose **Open with default app**, and verify
  that Windows opens the file in its registered default application.
- [ ] Close Explorer and the default application. No stray PowerShell console
  window or orphaned picker process remains.

## 4. Desktop shortcut

- [ ] Open **Settings → About** and click **Send to desktop**.
- [ ] `Git GUI Expand.lnk` appears on the current user's desktop and the
  application reports the shortcut path.
- [ ] The shortcut targets the root `GitGuiExpandLauncher.exe`, uses the
  software directory as its working directory, and displays the application
  icon.
- [ ] Launching the shortcut starts the candidate application and uses the same
  `userdata\` directory.
- [ ] Remove the shortcut after acceptance or when deleting the disposable
  installation.

## 5. Git and PortableGit activation

Use a clean Windows VM without Git for Windows for the bundled-runtime cases.
Do not temporarily rename or alter a system Git installation.

- [ ] With the standard package and system Git installed, **Settings → Git**
  reports Git available from the system source and the application can read
  repository status.
- [ ] With the PortableGit package and no system Git available, the application
  reports Git available from **Bundled** and repository status still opens.
- [ ] **Settings → Git** displays the pinned PortableGit version and offers
  **Add PortableGit to User PATH** only for the bundled runtime.
- [ ] In a new terminal before integration, record the output of `where git` and
  `git --version`; it must not identify the managed runtime.
- [ ] Add the user PATH entry and confirm. Unrelated PATH entries remain intact,
  a backup is created under `userdata\git-path-backups`, and a newly opened
  terminal resolves `git` through
  `runtime\git\current\cmd\git.exe`.
- [ ] Remove the managed user PATH entry. Only that managed entry is removed;
  unrelated user PATH entries remain intact.
- [ ] On an elevated disposable VM, repeat add and remove for **System PATH**.
  Cancelling the elevation prompt must change nothing.
- [ ] Restore the VM snapshot or confirm the user and system PATH values match
  their pre-test values before deleting the installation.

## 6. Launcher restart and rollback

### Successful restart

- [ ] Launch through the root Launcher and verify `current-version.txt` matches
  the running version.
- [ ] Start an approved update drill. The application reports preparation,
  download or preparation, verification, extraction, and restart progress
  without a misleading success state.
- [ ] The application exits, the Launcher waits for it, starts the selected
  version, and `userdata\updates\launcher.log` records a startup check pass.
- [ ] Settings, recent repositories, logs, and managed runtime data remain
  available after the restart.

### Rollback drill

Perform this only in a disposable copy of an extracted package. Never alter a
live installation or a repository to simulate a failed application build.

1. Copy the extracted package to a temporary acceptance directory.
2. Record the current valid version as version A.
3. Copy `versions\A\` to a new safe version directory, such as
   `versions\9.9.9-acceptance\`.
4. In that disposable copy only, replace
   `versions\9.9.9-acceptance\git_gui_expand.exe` with a copy of
   `%SystemRoot%\System32\where.exe`. Keep `data\app.so`; this makes the test
   payload exit inside the Launcher's eight-second startup health window.
5. Write `9.9.9-acceptance` as the only content of `pending-version.txt`.
6. Start the root `GitGuiExpandLauncher.exe`.

- [ ] Version A visibly starts instead of the deliberately failing payload.
- [ ] `current-version.txt` contains version A again, and
  `rollback-version.txt` is removed.
- [ ] `userdata\updates\launcher.log` records the switch to the pending version,
  its early exit during the startup check, and the rollback to version A.
- [ ] Delete the disposable rollback installation after recording the evidence.

## 7. Update flow

- [ ] Open **Updates and release notes**, select GitHub, and run the update
  check. The page reports checking, success or failure, release notes, and the
  source that was queried.
- [ ] When the installed build is older than the latest public release, run the
  public update path. The downloaded ZIP digest must match the trusted GitHub
  asset metadata before activation.
- [ ] Repeat with Gitee when it is reachable. A Gitee mirror must use the digest
  from the matching GitHub tag and asset name; the updater must not activate a
  Gitee download when no trusted digest is available.
- [ ] Disconnect networking and check again. The application reports a network
  failure, leaves the active version intact, and does not show a success
  message.
- [ ] A standard-package update preserves an already validated managed runtime
  when one is installed.
- [ ] A PortableGit-package update activates its packaged runtime. An invalid
  packaged runtime prevents application activation and leaves the active
  version intact.

For candidate-specific acceptance, use an approved test Release when one is
available. Otherwise, record candidate activation as deferred and complete the
post-publication verification in section 8. The update engine itself must still
be exercised against a public release before the tag. Do not create a tag,
upload an asset, or alter a production Release merely to make this checklist
pass.

## 8. Candidate verification after approved publication

Complete this section only after the release owner grants fresh consent for the
tag and destination. Install the immediately previous retained release in a
clean VM, then use its update flow to install the newly published candidate.

- [ ] The update finds the approved candidate tag and Windows x64 ZIP.
- [ ] SHA-256 verification, extraction, restart, and Launcher startup check all
  pass.
- [ ] The running version, `current-version.txt`, and packaged `version.json`
  identify the approved candidate.
- [ ] The GitHub assets include standard, PortableGit, and runtime packages;
  Gitee includes only the retained standard packages.
- [ ] The instantiated Gitee standard package is byte-identical to the matching
  GitHub asset.

## 9. Acceptance decision

| Area | Result | Evidence or issue |
| --- | --- | --- |
| Package inspection | | |
| Native folder picker | | |
| File Explorer and default app | | |
| Desktop shortcut | | |
| PortableGit and PATH integration | | |
| Launcher restart and rollback | | |
| GitHub update | | |
| Gitee update | | |
| Candidate post-publication verification | | |

- [ ] Every applicable item is passed, or has a recorded exception naming the
  affected user behavior, cause, owner, and unresolved risk.
- [ ] Required PATH and desktop changes were restored.
- [ ] Disposable installations and rollback fixtures were removed.
- [ ] The release owner reviewed the evidence and recorded the final decision.

Required interaction may not be silently skipped. A failed or missing item
blocks the release until the failure is fixed or the remaining risk is
explicitly accepted by the user.
