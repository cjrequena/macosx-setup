#!/bin/bash
set -euo pipefail

# ========== Color Codes ==========
NONE='\033[0m'
RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
PURPLE='\033[1;35m'
CYAN='\033[1;36m'
WHITE='\033[1;37m'
BOLD='\033[1m'
UNDERLINE='\033[4m'

# ========== Helper Functions ==========
info()    { echo -e "${CYAN}ℹ️  $1${NONE}"; }
success() { echo -e "${GREEN}✅ $1${NONE}"; }
warn()    { echo -e "${YELLOW}⚠️  $1${NONE}"; }
error()   { echo -e "${RED}❌ $1${NONE}"; }

# ========== Check for Homebrew ==========
if ! command -v brew &>/dev/null; then
  warn "Homebrew is not installed. Installing Homebrew first..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || {
    error "Failed to install Homebrew!"
    exit 1
  }
  success "Homebrew installed successfully."
else
  info "Homebrew is already installed."
fi

# ========== Ansible Installation ==========
if ! command -v ansible &>/dev/null; then
  info "Installing Ansible via Homebrew..."
  brew install ansible || {
    error "Failed to install Ansible!"
    exit 1
  }
  success "Ansible installed successfully."
else
  success "You already have Ansible installed."
fi

# ========== Completion Message ==========
success "All done! 🎉"
