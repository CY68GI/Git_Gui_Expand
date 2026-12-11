#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)
BUNDLE_DIR="$REPO_ROOT/build/linux/x64/release/bundle"
OUTPUT_DIR="$REPO_ROOT/dist"
TEMPLATE_DIR="$REPO_ROOT/packaging/linux/deb"

usage() {
  printf 'Usage: %s --tag vX.Y.Z [--bundle DIR] [--output DIR]\n' "$0"
}

tag=
bundle_dir=$BUNDLE_DIR
output_dir=$OUTPUT_DIR
while [ "$#" -gt 0 ]; do
  case "$1" in
    --tag)
      [ "$#" -ge 2 ] || { usage >&2; exit 2; }
      tag=$2
      shift 2
      ;;
    --bundle)
      [ "$#" -ge 2 ] || { usage >&2; exit 2; }
      bundle_dir=$2
      shift 2
      ;;
    --output)
      [ "$#" -ge 2 ] || { usage >&2; exit 2; }
      output_dir=$2
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
done

[ -n "$tag" ] || { usage >&2; exit 2; }
version=${tag#v}
if ! printf '%s\n' "$version" | grep -Eq '^[0-9]+(\.[0-9]+){2}$'; then
  printf 'Invalid semantic version tag: %s\n' "$tag" >&2
  exit 2
fi
if [ "$(uname -m)" != "x86_64" ]; then
  printf 'The current DEB packager supports x86_64/amd64 only.\n' >&2
  exit 2
fi
for command_name in dpkg-deb install du find sort md5sum gzip sed awk xargs; do
  command -v "$command_name" >/dev/null 2>&1 || {
    printf 'Required command is missing: %s\n' "$command_name" >&2
    exit 1
  }
done
[ -x "$bundle_dir/git_gui_expand" ] || {
  printf 'Linux release bundle is missing: %s\n' "$bundle_dir" >&2
  exit 1
}

mkdir -p "$output_dir"
stage=$(mktemp -d "$REPO_ROOT/build/git-gui-expand-deb.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT

install -d "$stage/DEBIAN" \
  "$stage/usr/bin" \
  "$stage/usr/lib/git-gui-expand" \
  "$stage/usr/share/applications" \
  "$stage/usr/share/icons/hicolor/256x256/apps" \
  "$stage/usr/share/doc/git-gui-expand"
cp -a -- "$bundle_dir/." "$stage/usr/lib/git-gui-expand/"
install -m 0755 "$TEMPLATE_DIR/git-gui-expand" "$stage/usr/bin/git-gui-expand"
install -m 0644 "$TEMPLATE_DIR/git-gui-expand.desktop" \
  "$stage/usr/share/applications/git-gui-expand.desktop"
install -m 0644 "$REPO_ROOT/linux/icons/hicolor/256x256/apps/git_gui_expand.png" \
  "$stage/usr/share/icons/hicolor/256x256/apps/git_gui_expand.png"
install -m 0644 "$REPO_ROOT/LICENSE" "$stage/usr/share/doc/git-gui-expand/LICENSE"
install -m 0644 "$TEMPLATE_DIR/copyright" \
  "$stage/usr/share/doc/git-gui-expand/copyright"
install -m 0644 "$REPO_ROOT/README.md" "$stage/usr/share/doc/git-gui-expand/README.md"
install -m 0644 "$REPO_ROOT/README.zh-CN.md" \
  "$stage/usr/share/doc/git-gui-expand/README.zh-CN.md"
install -m 0644 "$REPO_ROOT/README.zh-TW.md" \
  "$stage/usr/share/doc/git-gui-expand/README.zh-TW.md"
gzip -9cn "$REPO_ROOT/CHANGELOG.md" \
  >"$stage/usr/share/doc/git-gui-expand/changelog.gz"

installed_size=$(du -sk "$stage/usr" | awk '{print $1}')
cat >"$stage/DEBIAN/control" <<EOF
Package: git-gui-expand
Version: ${version}-1
Section: vcs
Priority: optional
Architecture: amd64
Maintainer: CY68GI <CY68GI@users.noreply.github.com>
Installed-Size: $installed_size
Depends: git, libc6, libstdc++6, libgtk-3-0t64 | libgtk-3-0, libglu1-mesa, liblzma5, xdg-utils, zenity
Homepage: https://github.com/CY68GI/Git_Gui_Expand
Description: visual dual-pane workspace for Git repositories
 Git GUI Expand provides a visual interface over the local Git CLI for
 browsing, moving, renaming, reviewing, staging, committing, branching,
 remotes, stashes, and repository synchronization.
 .
 The installed Linux package stores user settings and logs in the XDG user
 data directory and integrates with the desktop application menu.
EOF

(
  cd -- "$stage"
  find usr -type f -print0 |
    sort -z |
    xargs -0 md5sum >DEBIAN/md5sums
)

package="$output_dir/git-gui-expand_${version}-1_amd64.deb"
rm -f -- "$package"
dpkg-deb --build --root-owner-group "$stage" "$package" >/dev/null
dpkg-deb --info "$package" >/dev/null
dpkg-deb --contents "$package" >/dev/null
printf '%s\n' "$package"
