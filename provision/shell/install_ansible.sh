#!/usr/bin/env bash
# Installs Ansible via Homebrew and the Galaxy collections the playbook needs.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

require_macos
ensure_brew_on_path || die "Homebrew is not installed. Run provision/shell/install_brew.sh first."

# ========== Ansible ==========
if command -v ansible-playbook >/dev/null 2>&1; then
  success "Ansible already installed ($(ansible --version 2>/dev/null | head -1))."
else
  info "Installing Ansible via Homebrew..."
  brew install ansible || die "Failed to install Ansible."
  success "Ansible installed."
fi

# ========== Galaxy collections ==========
info "Installing Ansible Galaxy requirements..."
ansible-galaxy collection install -r "$REPO_ROOT/provision/ansible/requirements.yml" \
  || die "Failed to install Ansible Galaxy collections."
success "Ansible is ready. 🎉"
