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

# ========== Homebrew Installation ==========
if ! command -v brew &>/dev/null; then
  info "Homebrew not found. Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || {
    error "Homebrew installation failed!"
    exit 1
  }
  success "Homebrew installed successfully."
else
  success "You already have Homebrew installed."
fi

# ========== Brew Update ==========
info "Updating Homebrew formulas..."
if brew update; then
  success "Brew formulas updated successfully."
else
  error "Brew update failed!"
  exit 1
fi

# ========== Completion Message ==========
success "Setup complete! 🍺"
