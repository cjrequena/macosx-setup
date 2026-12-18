#!/usr/bin/env bash
# Installs SDKMAN (https://sdkman.io) without touching shell rc files.
# dotfiles/.zshrc already loads it from $SDKMAN_DIR.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

require_macos
require_cmd curl
require_cmd zip
require_cmd unzip

export SDKMAN_DIR="${SDKMAN_DIR:-$HOME/.sdkman}"
init="$SDKMAN_DIR/bin/sdkman-init.sh"

if [[ -s "$init" ]]; then
  success "SDKMAN already installed at $SDKMAN_DIR."
else
  # The SDKMAN installer needs bash >= 4; macOS ships 3.2, so use Homebrew's bash.
  ensure_brew_on_path || die "Homebrew is required (it provides a modern bash)."
  modern_bash="$(brew --prefix)/bin/bash"
  if [[ ! -x "$modern_bash" ]]; then
    info "Installing a modern bash via Homebrew (required by the SDKMAN installer)..."
    brew install bash || die "Failed to install bash."
  fi

  info "Installing SDKMAN into $SDKMAN_DIR..."
  # rcupdate=false: don't append to ~/.zshrc / ~/.bashrc (our dotfiles handle it)
  curl -fsSL "https://get.sdkman.io?rcupdate=false" | "$modern_bash" \
    || die "SDKMAN installation failed."
  [[ -s "$init" ]] || die "SDKMAN installer finished but $init is missing."
  success "SDKMAN installed."
fi

# Show the version (sdkman-init uses unset variables, so relax strict mode).
set +u
# shellcheck disable=SC1090
source "$init"
sdk version 2>/dev/null | sed -n '1,3p' || true
set -u

success "SDKMAN is ready. Install a JDK with: sdk install java"
