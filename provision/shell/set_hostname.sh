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

# ========== Configuration ==========
NEW_NAME="aries-macbook"

# ========== Change Hostname ==========
info "Changing system hostnames to '${NEW_NAME}'..."

sudo scutil --set HostName "${NEW_NAME}" || { error "Failed to set HostName."; exit 1; }
sudo scutil --set LocalHostName "${NEW_NAME}" || { error "Failed to set LocalHostName."; exit 1; }
sudo scutil --set ComputerName "${NEW_NAME}" || { error "Failed to set ComputerName."; exit 1; }

# ========== Flush DNS Cache ==========
info "Flushing DNS cache..."
if dscacheutil -flushcache && sudo killall -HUP mDNSResponder 2>/dev/null; then
  success "DNS cache flushed successfully."
else
  warn "Unable to flush DNS cache completely — you may need to restart networking."
fi

# ========== Verification ==========
info "Verifying changes..."
echo
echo -e "${WHITE}HostName:${NONE}       $(scutil --get HostName)"
echo -e "${WHITE}LocalHostName:${NONE}  $(scutil --get LocalHostName)"
echo -e "${WHITE}ComputerName:${NONE}   $(scutil --get ComputerName)"
echo

# ========== Completion ==========
success "System hostname successfully changed to '${NEW_NAME}' 🎉"
