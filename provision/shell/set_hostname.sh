#!/usr/bin/env bash
# Sets HostName, LocalHostName and ComputerName.
# Usage: set_hostname.sh [name]   (or MAC_HOSTNAME=name set_hostname.sh)
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

require_macos

current="$(scutil --get ComputerName 2>/dev/null || hostname -s)"
name="${1:-${MAC_HOSTNAME:-}}"

if [[ -z "$name" ]]; then
  if [[ -t 0 ]]; then
    read -r -p "Hostname [${current}]: " name
  fi
  name="${name:-$current}"
fi

# LocalHostName (Bonjour) allows only letters, digits and hyphens.
local_name="$(printf '%s' "$name" | tr -cs '[:alnum:]-' '-' | sed -E 's/^-+//; s/-+$//')"
[[ -n "$local_name" ]] || die "Invalid hostname: '$name'."

if [[ "$(scutil --get HostName 2>/dev/null || true)" == "$local_name" \
   && "$(scutil --get LocalHostName 2>/dev/null || true)" == "$local_name" \
   && "$current" == "$name" ]]; then
  success "Hostname already set to '${name}'. Nothing to do."
  exit 0
fi

info "Setting hostname to '${name}' (LocalHostName: '${local_name}')..."
sudo scutil --set ComputerName  "$name"       || die "Failed to set ComputerName."
sudo scutil --set HostName      "$local_name" || die "Failed to set HostName."
sudo scutil --set LocalHostName "$local_name" || die "Failed to set LocalHostName."

info "Flushing DNS cache..."
if sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder 2>/dev/null; then
  success "DNS cache flushed."
else
  warn "Could not fully flush the DNS cache; a reboot may be needed."
fi

printf '\n%sHostName:%s       %s\n'   "$WHITE" "$NONE" "$(scutil --get HostName)"
printf '%sLocalHostName:%s  %s\n'     "$WHITE" "$NONE" "$(scutil --get LocalHostName)"
printf '%sComputerName:%s   %s\n\n'   "$WHITE" "$NONE" "$(scutil --get ComputerName)"
success "Hostname set to '${name}'. 🎉"
