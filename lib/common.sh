#!/usr/bin/env bash
# Shared helpers for provisioning scripts. Source it, don't execute it:
#   source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

# Guard against double sourcing
[[ -n "${__COMMON_SH_LOADED:-}" ]] && return 0
__COMMON_SH_LOADED=1

# ========== Paths ==========
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export REPO_ROOT

# ========== Colors (disabled when not a TTY or NO_COLOR is set) ==========
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  NONE=$'\033[0m'; RED=$'\033[1;31m'; GREEN=$'\033[1;32m'; YELLOW=$'\033[1;33m'
  PURPLE=$'\033[1;35m'; CYAN=$'\033[1;36m'; WHITE=$'\033[1;37m'
else
  NONE=''; RED=''; GREEN=''; YELLOW=''; PURPLE=''; CYAN=''; WHITE=''
fi
export NONE RED GREEN YELLOW PURPLE CYAN WHITE

# ========== Logging ==========
section() { printf '\n%s========== %s ==========%s\n\n' "$PURPLE" "$*" "$NONE"; }
info()    { printf '%sℹ️  %s%s\n' "$CYAN"   "$*" "$NONE"; }
success() { printf '%s✅ %s%s\n' "$GREEN"  "$*" "$NONE"; }
warn()    { printf '%s⚠️  %s%s\n' "$YELLOW" "$*" "$NONE" >&2; }
error()   { printf '%s❌ %s%s\n' "$RED"    "$*" "$NONE" >&2; }
die()     { error "$*"; exit 1; }

# ========== Guards ==========
require_macos() {
  [[ "$(uname -s)" == "Darwin" ]] || die "This script only runs on macOS."
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Required command '$1' not found."
}

# ========== Homebrew ==========
# Puts brew on PATH for the current process (Apple Silicon or Intel).
ensure_brew_on_path() {
  command -v brew >/dev/null 2>&1 && return 0
  local candidate
  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$candidate" ]]; then
      eval "$("$candidate" shellenv)"
      return 0
    fi
  done
  return 1
}

# ========== Prompts ==========
# confirm "Question?" -> returns 0 on yes. Defaults to no; auto-yes when ASSUME_YES=1.
confirm() {
  [[ "${ASSUME_YES:-0}" == "1" ]] && return 0
  local reply
  read -r -p "$1 [y/N] " reply
  [[ "$reply" =~ ^[Yy]([Ee][Ss])?$ ]]
}
