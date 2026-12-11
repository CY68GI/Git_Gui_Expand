# Linux DEB Acceptance Checklist

Complete this checklist on Debian or Ubuntu AMD64 for the exact release tag.
Record the package SHA-256, distribution version, desktop environment, failures,
and accepted risks. This checklist does not authorize a source push or Release
upload.

## Package inspection

- [ ] `dpkg-deb --info dist/git-gui-expand_<version>-1_amd64.deb` reports package
  `git-gui-expand`, architecture `amd64`, and the expected version.
- [ ] Declared dependencies include Git, GTK3, GLU, XZ, `xdg-utils`, and
  `zenity`; `apt install` can resolve them.
- [ ] The package contains `/usr/bin/git-gui-expand`,
  `/usr/lib/git-gui-expand/git_gui_expand`, the desktop file, and the icon.
- [ ] The package contains license, copyright, README, and compressed changelog
  files under `/usr/share/doc/git-gui-expand/`.
- [ ] No `userdata`, repository data, PortableGit runtime, or Windows launcher is
  packaged.

## Install and launch

- [ ] Install with `sudo apt install ./git-gui-expand_<version>-1_amd64.deb`.
- [ ] Launch **Git GUI Expand** from the desktop application menu.
- [ ] Run `git-gui-expand` from a terminal and verify the same application opens.
- [ ] The application creates data only beneath
  `${XDG_DATA_HOME:-$HOME/.local/share}/git_gui_expand/`.
- [ ] Settings and `normal`/`detailed` logs persist after closing and reopening.

## Linux integration

- [ ] Open an initialized Git repository through the system folder picker.
- [ ] **Project folder** opens the same repository directory with `xdg-open`.
- [ ] The file context menu opens the containing directory and the default app.
- [ ] File operations, branch actions, commit planning, and push controls are
  readable and usable at supported font sizes and both themes.
- [ ] A missing Git executable produces a visible installation-guidance error.

## Upgrade and removal

- [ ] Install over the previous DEB and verify settings and logs remain.
- [ ] Remove with `sudo apt remove git-gui-expand`; user data remains.
- [ ] Reinstall and verify the existing user data is reopened.

## Release evidence

- [ ] GitHub and Gitee contain the same DEB filename and SHA-256.
- [ ] The GitHub Release notes are limited to the previous-tag-to-current-tag
  range.
- [ ] The Gitee Release keeps only the current and previous Linux DEBs.
