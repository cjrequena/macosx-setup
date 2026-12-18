#!/usr/bin/env bash
# macOS provisioning entry point. Run ./setup.sh --help for options.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=lib/common.sh
source ./lib/common.sh

ALL_STEPS=(hostname brew ansible playbook sdkman dotfiles)

usage() {
  cat <<USAGE
Usage: ./setup.sh [options]

Steps (run in this order): ${ALL_STEPS[*]}

Options:
  --hostname NAME     Hostname to set (default: prompt, or \$MAC_HOSTNAME)
  --skip-hostname     Don't touch the hostname
  --only STEP[,STEP]  Run only the given step(s)
  --skip STEP[,STEP]  Skip the given step(s)
  --upgrade           Upgrade all Homebrew packages during the playbook step
  --check             Run the playbook in --check --diff mode (no changes)
  -y, --yes           Don't ask for confirmation
  -h, --help          Show this help
USAGE
}

# ========== Arguments ==========
only=""; skip=""; hostname_arg=""; upgrade=false; check=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --hostname)      hostname_arg="${2:?--hostname needs a value}"; shift 2 ;;
    --skip-hostname) skip="${skip:+$skip,}hostname"; shift ;;
    --only)          only="${2:?--only needs a value}"; shift 2 ;;
    --skip)          skip="${skip:+$skip,}${2:?--skip needs a value}"; shift 2 ;;
    --upgrade)       upgrade=true; shift ;;
    --check)         check=true; shift ;;
    -y|--yes)        export ASSUME_YES=1; shift ;;
    -h|--help)       usage; exit 0 ;;
    *)               error "Unknown option: $1"; usage; exit 2 ;;
  esac
done

in_list() { [[ ",$2," == *",$1,"* ]]; }
should_run() {
  if [[ -n "$only" ]]; then in_list "$1" "$only"; elif in_list "$1" "$skip"; then return 1; fi
}

for s in ${only//,/ } ${skip//,/ }; do
  in_list "$s" "$(IFS=,; echo "${ALL_STEPS[*]}")" || die "Unknown step: $s"
done

require_macos

# ========== Logging ==========
mkdir -p logs
LOG_FILE="logs/provision_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG_FILE") 2>&1
info "Logging to $LOG_FILE"

# ========== sudo keep-alive ==========
if should_run hostname || should_run brew; then
  info "Some steps need administrator rights."
  sudo -v
  while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
  SUDO_KEEPALIVE_PID=$!
  trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT
fi

run_step() {
  local name="$1" title="$2"; shift 2
  should_run "$name" || { info "Skipping step '$name'."; return 0; }
  section "$title"
  if "$@"; then
    success "$title: done."
  else
    die "$title: failed. See $LOG_FILE"
  fi
  ensure_brew_on_path || true
}

playbook() {
  local args=(-i provision/ansible/inventory.ini provision/ansible/playbook.yml)
  $upgrade && args+=(-e upgrade_homebrew_packages=true)
  $check   && args+=(--check --diff)
  ANSIBLE_CONFIG=provision/ansible/ansible.cfg ansible-playbook "${args[@]}"
}

# ========== Steps ==========
run_step hostname "Setting hostname"     bash provision/shell/set_hostname.sh ${hostname_arg:+"$hostname_arg"}
run_step brew     "Installing Homebrew"  bash provision/shell/install_brew.sh
run_step ansible  "Installing Ansible"   bash provision/shell/install_ansible.sh
run_step playbook "Running Ansible playbook" playbook
run_step sdkman   "Installing SDKMAN"    bash provision/shell/install_sdkman.sh
run_step dotfiles "Linking dotfiles"     bash provision/shell/link_dotfiles.sh

section "Provisioning complete 🎉"
success "Your macOS environment is configured."
info "Open a new terminal (or run 'exec zsh -l') to load the new shell configuration."
info "Log saved to $LOG_FILE"
