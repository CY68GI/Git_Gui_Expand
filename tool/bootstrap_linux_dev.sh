#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)
MANIFEST_PATH=${GIT_GUI_LINUX_MANIFEST:-"$REPO_ROOT/tool/linux_development_manifest.json"}

log() {
  printf '[linux-dev] %s\n' "$*"
}

die() {
  printf '[linux-dev] ERROR: %s\n' "$*" >&2
  exit 1
}

warn() {
  printf '[linux-dev] WARNING: %s\n' "$*" >&2
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || die "Required command is missing: $1"
}

sha256_matches() {
  local expected=$1
  local file=$2
  local actual
  actual=$(sha256sum "$file" | awk '{print $1}')
  [ "$actual" = "$expected" ]
}

verify_sha256() {
  local expected=$1
  local file=$2
  sha256_matches "$expected" "$file" || die "SHA-256 mismatch for $file (expected $expected)"
}

download_once() {
  local url=$1
  local output=$2
  local sha256=$3
  if [ -f "$output" ] && sha256_matches "$sha256" "$output"; then
    log "Using cached $(basename "$output")"
    return
  fi
  log "Downloading $url"
  if ! curl --fail --location --retry 2 --output "$output.part" "$url"; then
    rm -f -- "$output.part"
    return 1
  fi
  if ! sha256_matches "$sha256" "$output.part"; then
    rm -f -- "$output.part"
    return 2
  fi
  mv -f -- "$output.part" "$output"
}

eval "$(python3 - "$MANIFEST_PATH" <<'PY'
import json
import os
import shlex
import sys

path = sys.argv[1]
with open(path, encoding='utf-8') as handle:
    data = json.load(handle)

paths = data['paths']
print(f"EXPECTED_DISTRO={shlex.quote(data['distro'])}")
print(f"EXPECTED_ARCH={shlex.quote(data['architecture'])}")
print(f"FLUTTER_VERSION={shlex.quote(data['flutter']['version'])}")
print(f"DART_VERSION={shlex.quote(data['flutter']['dartVersion'])}")
print(f"FLUTTER_URL={shlex.quote(data['flutter']['archiveUrl'])}")
print(f"FLUTTER_MIRROR_URL={shlex.quote(data['flutter'].get('mirrorArchiveUrl', data['flutter']['archiveUrl']))}")
print(f"FLUTTER_SHA256={shlex.quote(data['flutter']['archiveSha256'])}")
print(f"FLUTTER_GIT_REVISION={shlex.quote(data['flutter']['gitRevision'])}")
print(f"FLUTTER_SDK_PATH={shlex.quote(os.path.expandvars(paths['flutterSdk']))}")
print(f"NODE_VERSION={shlex.quote(data['node']['version'])}")
print(f"NPM_VERSION={shlex.quote(data['node']['npmVersion'])}")
print(f"NODE_URL={shlex.quote(data['node']['archiveUrl'])}")
print(f"NODE_SHA256={shlex.quote(data['node']['archiveSha256'])}")
print(f"NODE_ROOT_PATH={shlex.quote(os.path.expandvars(paths['nodeRoot']))}")
print(f"LOCAL_BIN_PATH={shlex.quote(os.path.expandvars(paths['localBin']))}")
print(f"OPENSPEC_VERSION={shlex.quote(data['openSpec']['version'])}")
print(f"OPENSPEC_PACKAGE={shlex.quote(data['openSpec']['npmPackage'])}")
print(f"APT_PACKAGES={shlex.quote(' '.join(data['aptPackages']))}")
PY
)"

FLUTTER_SDK=${LINUX_FLUTTER_SDK:-$FLUTTER_SDK_PATH}
NODE_ROOT=${LINUX_NODE_ROOT:-$NODE_ROOT_PATH}
LOCAL_BIN=${LINUX_LOCAL_BIN:-$LOCAL_BIN_PATH}

case "$FLUTTER_SDK" in
  /mnt/*) die "The Linux Flutter SDK must live on the Linux filesystem, not $FLUTTER_SDK" ;;
esac
case "$NODE_ROOT" in
  /mnt/*) die "Node must be installed on the Linux filesystem, not $NODE_ROOT" ;;
esac
case "$REPO_ROOT" in
  /mnt/*) warn "This checkout is on /mnt/c. Create an ext4 checkout such as $HOME/src/Git_Gui_Expand for Linux builds." ;;
esac

require_command python3
require_command curl
require_command sha256sum
require_command tar
require_command xz
require_command git
require_command dpkg-query

[ -r /etc/os-release ] || die "/etc/os-release is unavailable; Ubuntu is required"
actual_distro=$(. /etc/os-release && printf '%s-%s' "${ID:-unknown}" "${VERSION_ID:-unknown}")
[ "$actual_distro" = "$EXPECTED_DISTRO" ] || die "Expected $EXPECTED_DISTRO but found $actual_distro"
actual_arch=$(uname -m)
[ "$actual_arch" = "$EXPECTED_ARCH" ] || die "Expected $EXPECTED_ARCH but found $actual_arch"
if grep -qi microsoft /proc/version 2>/dev/null; then
  log "Validated Ubuntu $actual_distro on WSL ($actual_arch)"
else
  log "Validated Ubuntu $actual_distro on native Linux ($actual_arch)"
fi

missing_packages=()
for package in $APT_PACKAGES; do
  if ! dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q 'install ok installed'; then
    missing_packages+=("$package")
  fi
done

if [ "${#missing_packages[@]}" -gt 0 ]; then
  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    SUDO=()
  elif command -v sudo >/dev/null 2>&1; then
    if [ "${GIT_GUI_NONINTERACTIVE:-0}" = "1" ]; then
      sudo -n true >/dev/null 2>&1 || die "Non-interactive mode requires passwordless sudo for apt packages"
    else
      sudo -v || die "sudo authentication is required for apt packages"
    fi
    SUDO=(sudo)
  else
    die "sudo is required to install Linux build packages"
  fi
  log "Installing ${#missing_packages[@]} missing apt packages"
  "${SUDO[@]}" apt-get update
  DEBIAN_FRONTEND=noninteractive "${SUDO[@]}" apt-get install -y --no-install-recommends "${missing_packages[@]}"
else
  log "All pinned apt packages are already installed"
fi

mkdir -p -- "$HOME/development" "$HOME/.cache/git_gui_expand/downloads" "$LOCAL_BIN"

flutter_archive="$HOME/.cache/git_gui_expand/downloads/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
if [ -x "$FLUTTER_SDK/bin/flutter" ] && [ "$(git -C "$FLUTTER_SDK" rev-parse HEAD 2>/dev/null || true)" = "$FLUTTER_GIT_REVISION" ]; then
  log "Flutter $FLUTTER_VERSION is already installed at $FLUTTER_SDK"
else
  [ ! -e "$FLUTTER_SDK" ] || die "Existing Flutter SDK at $FLUTTER_SDK is not the pinned revision; move it aside and rerun"
  if ! download_once "${GIT_GUI_FLUTTER_ARCHIVE_URL:-$FLUTTER_MIRROR_URL}" "$flutter_archive" "$FLUTTER_SHA256"; then
    warn "Mirror download failed; retrying the official Flutter archive"
    download_once "$FLUTTER_URL" "$flutter_archive" "$FLUTTER_SHA256" || die "Could not download the pinned Flutter archive"
  fi
  temp_dir=$(mktemp -d "$HOME/development/.flutter-extract.XXXXXX")
  if ! tar -xJf "$flutter_archive" -C "$temp_dir"; then
    rm -rf -- "$temp_dir"
    die "Could not extract the Flutter archive"
  fi
  mv -- "$temp_dir/flutter" "$FLUTTER_SDK"
  rm -rf -- "$temp_dir"
  log "Installed Flutter $FLUTTER_VERSION at $FLUTTER_SDK"
fi

export PATH="$FLUTTER_SDK/bin:$PATH"
flutter config --no-analytics >/dev/null
flutter precache --linux

node_archive="$HOME/.cache/git_gui_expand/downloads/node-v${NODE_VERSION}-linux-x64.tar.xz"
if [ -x "$NODE_ROOT/bin/node" ] && [ "$($NODE_ROOT/bin/node --version)" = "v$NODE_VERSION" ]; then
  log "Node $NODE_VERSION is already installed at $NODE_ROOT"
else
  [ ! -e "$NODE_ROOT" ] || die "Existing Node at $NODE_ROOT is not the pinned version; move it aside and rerun"
  download_once "$NODE_URL" "$node_archive" "$NODE_SHA256"
  temp_dir=$(mktemp -d "$HOME/development/.node-extract.XXXXXX")
  if ! tar -xJf "$node_archive" -C "$temp_dir"; then
    rm -rf -- "$temp_dir"
    die "Could not extract the Node archive"
  fi
  mv -- "$temp_dir/node-v${NODE_VERSION}-linux-x64" "$NODE_ROOT"
  rm -rf -- "$temp_dir"
  log "Installed Node $NODE_VERSION at $NODE_ROOT"
fi

ln -sfn -- "$NODE_ROOT/bin/node" "$LOCAL_BIN/node"
ln -sfn -- "$NODE_ROOT/bin/npm" "$LOCAL_BIN/npm"
ln -sfn -- "$NODE_ROOT/bin/npx" "$LOCAL_BIN/npx"

export PATH="$LOCAL_BIN:$PATH"
if ! "$LOCAL_BIN/openspec" --version 2>/dev/null | grep -Fxq "$OPENSPEC_VERSION"; then
  log "Installing OpenSpec $OPENSPEC_VERSION"
  npm_config_cache="$HOME/.cache/npm" npm install --global --prefix "$HOME/.local" "$OPENSPEC_PACKAGE"
fi

mkdir -p -- "$HOME/.config/git_gui_expand"
cat >"$HOME/.config/git_gui_expand/linux_env.sh" <<EOF
export PATH="$FLUTTER_SDK/bin:$LOCAL_BIN:\$PATH"
export PUB_CACHE="\$HOME/.cache/pub"
EOF

log "Flutter: $($FLUTTER_SDK/bin/flutter --version | head -n 1)"
log "Dart: $("$FLUTTER_SDK/bin/dart" --version 2>&1 | head -n 1)"
log "Node: $($LOCAL_BIN/node --version)"
log "npm: $($LOCAL_BIN/npm --version)"
log "OpenSpec: $($LOCAL_BIN/openspec --version)"
log "Linux dev bootstrap complete"
log "Run: source $HOME/.config/git_gui_expand/linux_env.sh"
