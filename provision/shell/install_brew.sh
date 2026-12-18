#!/usr/bin/env bash
# Installs Xcode Command Line Tools and Homebrew, then updates Homebrew.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

require_macos

# ========== Xcode Command Line Tools ==========
if xcode-select -p >/dev/null 2>&1; then
  success "Xcode Command Line Tools already installed."
else
  info "Installing Xcode Command Line Tools (a system dialog will appear)..."
  xcode-select --install || true
  info "Waiting for the Command Line Tools installation to finish..."
  until xcode-select -p >/dev/null 2>&1; do sleep 10; done
  success "Xcode Command Line Tools installed."
fi

# ========== Homebrew ==========
if ensure_brew_on_path; then
  success "Homebrew already installed at $(brew --prefix)."
else
  info "Installing Homebrew..."
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" \
    || die "Homebrew installation failed."
  ensure_brew_on_path || die "Homebrew installed but 'brew' could not be found."
  success "Homebrew installed at $(brew --prefix)."
fi

# ========== Update ==========
info "Updating Homebrew..."
brew update || die "brew update failed."
success "Homebrew is up to date. 🍺"
