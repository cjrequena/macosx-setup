#!/usr/bin/env bash
# Symlinks every file in dotfiles/ into $HOME, backing up anything already there.
# Files ending in .example are templates: they're copied (without the suffix) only if missing.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

src_dir="$REPO_ROOT/dotfiles"
ts="$(date +%Y%m%d_%H%M%S)"
shopt -s dotglob nullglob

for src in "$src_dir"/*; do
  [[ -f "$src" ]] || continue
  name="$(basename "$src")"

  # Templates -> copy once, never overwrite (these hold private, per-machine values).
  if [[ "$name" == *.example ]]; then
    dest="$HOME/${name%.example}"
    if [[ -e "$dest" ]]; then
      info "$dest exists; leaving it alone."
    else
      cp "$src" "$dest"
      chmod 600 "$dest"
      success "Created $dest from template. Edit it with your own values."
    fi
    continue
  fi

  dest="$HOME/$name"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    info "$dest already linked."
    continue
  fi

  if [[ -e "$dest" || -L "$dest" ]]; then
    mv "$dest" "$dest.bak.$ts"
    warn "Backed up existing $dest to $dest.bak.$ts"
    if [[ "$name" == ".zshrc" ]]; then
      warn "Move any private or machine-specific lines (tokens, extra PATHs) from $dest.bak.$ts into ~/.zshrc.local."
    fi
  fi

  ln -s "$src" "$dest"
  success "Linked $dest → $src"
done
