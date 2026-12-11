#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)
MANIFEST_PATH=${GIT_GUI_LINUX_MANIFEST:-"$REPO_ROOT/tool/linux_development_manifest.json"}
ENV_FILE=${GIT_GUI_LINUX_ENV_FILE:-"$HOME/.config/git_gui_expand/linux_env.sh"}

if [ -r "$ENV_FILE" ]; then
  # shellcheck disable=SC1090
  . "$ENV_FILE"
fi

failures=0
warnings=0
pass() { printf 'PASS  %s\n' "$*"; }
warn() { warnings=$((warnings + 1)); printf 'WARN  %s\n' "$*" >&2; }
fail() { failures=$((failures + 1)); printf 'FAIL  %s\n' "$*" >&2; }
section() { printf '\n[%s]\n' "$*"; }

on_linux_fs() {
  case "$1" in /mnt/*) return 1 ;; *) return 0 ;; esac
}

check_command_path() {
  local label=$1 name=$2 resolved
  if ! resolved=$(command -v "$name" 2>/dev/null); then
    fail "$label is not available on PATH ($name)"
    return 1
  fi
  if ! on_linux_fs "$resolved"; then
    fail "$label resolves to a Windows-mounted path: $resolved"
    return 1
  fi
  pass "$label: $resolved"
}

check_required_path() {
  local label=$1 path=$2
  if [ -z "$path" ]; then
    fail "$label path is empty"
  elif ! on_linux_fs "$path"; then
    fail "$label must be on the Linux filesystem: $path"
  else
    pass "$label path: $path"
  fi
}

extract_version() {
  printf '%s\n' "$1" | grep -Eo '[0-9]+(\.[0-9]+)+([-.][0-9A-Za-z]+)*' | head -n 1
}

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
  cat <<'EOF'
Usage: tool/check_linux_dev_environment.sh

Checks the pinned Linux Flutter, Node, OpenSpec, desktop build dependencies,
ext4 workspace/cache placement, and generated package paths. Exit code 0 means
all required checks passed; warnings do not fail the command.
EOF
  exit 0
fi

printf 'Git GUI Expand Linux development environment check\n'
printf 'Repository: %s\n' "$REPO_ROOT"

expected_distro=ubuntu-26.04
expected_architecture=x86_64
expected_flutter_version=
expected_dart_version=
expected_node_version=
expected_npm_version=
expected_openspec_version=
declared_flutter_sdk=
declared_node_root=
declared_local_bin=

section "Manifest"
if [ ! -r "$MANIFEST_PATH" ]; then
  fail "Linux development manifest is missing: $MANIFEST_PATH"
elif ! command -v python3 >/dev/null 2>&1; then
  fail "python3 is required to read $MANIFEST_PATH"
else
  manifest_output=$(python3 - "$MANIFEST_PATH" <<'PY'
import json, os, shlex, sys
with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)
paths = data["paths"]
print(f"expected_distro={shlex.quote(data['distro'])}")
print(f"expected_architecture={shlex.quote(data['architecture'])}")
print(f"expected_flutter_version={shlex.quote(data['flutter']['version'])}")
print(f"expected_dart_version={shlex.quote(data['flutter']['dartVersion'])}")
print(f"expected_node_version={shlex.quote(data['node']['version'])}")
print(f"expected_npm_version={shlex.quote(data['node']['npmVersion'])}")
print(f"expected_openspec_version={shlex.quote(data['openSpec']['version'])}")
print(f"declared_flutter_sdk={shlex.quote(os.path.expandvars(paths['flutterSdk']))}")
print(f"declared_node_root={shlex.quote(os.path.expandvars(paths['nodeRoot']))}")
print(f"declared_local_bin={shlex.quote(os.path.expandvars(paths['localBin']))}")
PY
)
  if [ -n "$manifest_output" ]; then
    eval "$manifest_output"
    pass "Manifest parsed: $MANIFEST_PATH"
  else
    fail "Manifest could not be parsed: $MANIFEST_PATH"
  fi
fi

section "OS and filesystem"
if [ -r /etc/os-release ]; then
  os_id=$(. /etc/os-release && printf '%s-%s' "${ID:-unknown}" "${VERSION_ID:-unknown}")
  os_pretty=$(. /etc/os-release && printf '%s' "${PRETTY_NAME:-unknown}")
  if [ "$os_id" = "$expected_distro" ]; then
    pass "OS: $os_pretty"
  else
    warn "OS is $os_pretty; manifest targets $expected_distro"
  fi
else
  fail "/etc/os-release is unavailable"
fi

architecture=$(uname -m 2>/dev/null || true)
if [ "$architecture" = "$expected_architecture" ]; then
  pass "Architecture: $architecture"
else
  fail "Architecture $architecture does not match $expected_architecture"
fi

if grep -qi microsoft /proc/version 2>/dev/null; then
  pass "Runtime: WSL"
else
  pass "Runtime: native Linux"
fi

repo_fs=$(stat -f -c '%T' "$REPO_ROOT" 2>/dev/null || true)
case "$repo_fs" in
  ext2|ext3|ext4|ext2/ext3)
    pass "Repository filesystem: $repo_fs ($REPO_ROOT)"
    ;;
  v9fs|drvfs)
    fail "Repository must be on an ext-formatted Linux workspace ($REPO_ROOT)"
    ;;
  *)
    if on_linux_fs "$REPO_ROOT"; then
      warn "Repository uses $repo_fs rather than ext4 ($REPO_ROOT)"
    else
      fail "Repository is on a Windows-mounted path ($REPO_ROOT)"
    fi
    ;;
esac

section "Linux SDK and tools"
if check_command_path "Flutter" flutter; then
  actual_flutter=$(extract_version "$(flutter --version 2>&1 || true)")
  if [ "$actual_flutter" = "$expected_flutter_version" ]; then
    pass "Flutter version: $actual_flutter"
  else
    fail "Flutter ${actual_flutter:-unknown} does not match $expected_flutter_version"
  fi
  flutter_root=$(cd -- "$(dirname -- "$(command -v flutter)")/.." && pwd -P)
  check_required_path "Flutter SDK" "$flutter_root"
fi

if check_command_path "Dart" dart; then
  actual_dart=$(extract_version "$(dart --version 2>&1 || true)")
  if [ "$actual_dart" = "$expected_dart_version" ]; then
    pass "Dart version: $actual_dart"
  else
    fail "Dart ${actual_dart:-unknown} does not match $expected_dart_version"
  fi
fi

if check_command_path "CMake" cmake; then
  pass "CMake version: $(cmake --version | head -n 1)"
fi
if check_command_path "Ninja" ninja; then
  pass "Ninja version: $(ninja --version)"
fi
if check_command_path "Clang" clang; then
  pass "Clang version: $(clang --version | head -n 1)"
fi
if check_command_path "pkg-config" pkg-config; then
  if gtk_version=$(pkg-config --modversion gtk+-3.0 2>/dev/null); then
    pass "GTK3 development files: $gtk_version"
  else
    fail "GTK3 development package (gtk+-3.0.pc) is unavailable"
  fi
fi
if check_command_path "Git" git; then
  pass "Git version: $(git --version)"
fi
if check_command_path "dpkg-deb" dpkg-deb; then
  pass "dpkg-deb version: $(dpkg-deb --version | head -n 1)"
fi
if check_command_path "Zenity" zenity; then
  pass "Zenity version: $(zenity --version 2>/dev/null || true)"
fi
if check_command_path "desktop-file-validate" desktop-file-validate; then
  pass "Desktop file validator: available"
fi

section "Node and OpenSpec"
if check_command_path "Node" node; then
  actual_node=$(node --version 2>/dev/null | sed 's/^v//')
  if [ "$actual_node" = "$expected_node_version" ]; then
    pass "Node version: $actual_node"
  else
    fail "Node ${actual_node:-unknown} does not match $expected_node_version"
  fi
fi
if check_command_path "npm" npm; then
  actual_npm=$(npm --version 2>/dev/null || true)
  if [ "$actual_npm" = "$expected_npm_version" ]; then
    pass "npm version: $actual_npm"
  else
    fail "npm ${actual_npm:-unknown} does not match $expected_npm_version"
  fi
fi
if check_command_path "OpenSpec" openspec; then
  actual_openspec=$(openspec --version 2>/dev/null | head -n 1)
  if [ "$actual_openspec" = "$expected_openspec_version" ]; then
    pass "OpenSpec version: $actual_openspec"
  else
    fail "OpenSpec ${actual_openspec:-unknown} does not match $expected_openspec_version"
  fi
fi

section "Cache ownership and generated paths"
pub_cache=${PUB_CACHE:-}
if [ -n "$pub_cache" ]; then
  check_required_path "PUB_CACHE" "$pub_cache"
else
  warn "PUB_CACHE is not set; source $ENV_FILE or bootstrap Linux again"
fi

for generated_name in .dart_tool build; do
  generated_path="$REPO_ROOT/$generated_name"
  if [ -e "$generated_path" ] || [ -L "$generated_path" ]; then
    resolved=$(readlink -f "$generated_path" 2>/dev/null || printf '%s' "$generated_path")
    if on_linux_fs "$resolved"; then
      pass "$generated_name is on the Linux filesystem: $resolved"
    else
      fail "$generated_name points at a Windows-mounted path: $resolved"
    fi
  fi
done

package_config="$REPO_ROOT/.dart_tool/package_config.json"
if [ -f "$package_config" ]; then
  if grep -Eq 'file:///(mnt/[a-zA-Z]/|/[A-Za-z]:/)' "$package_config"; then
    fail "package_config.json contains Windows-mounted package roots: $package_config"
  else
    pass "package_config.json contains no Windows-mounted package roots"
  fi
fi

if [ -n "$declared_flutter_sdk" ]; then
  check_required_path "Declared Flutter SDK" "$declared_flutter_sdk"
fi
if [ -n "$declared_node_root" ]; then
  check_required_path "Declared Node root" "$declared_node_root"
fi
if [ -n "$declared_local_bin" ]; then
  check_required_path "Declared local bin" "$declared_local_bin"
fi

printf '\nSummary: %d failure(s), %d warning(s)\n' "$failures" "$warnings"
if [ "$failures" -gt 0 ]; then
  exit 1
fi
printf 'Linux development environment is ready.\n'
