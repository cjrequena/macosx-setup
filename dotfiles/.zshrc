# =====================================================================================================
# ~/.zshrc: interactive shell configuration.
# Private values (tokens, account helpers) go in ~/.zshrc.local (untracked).
# =====================================================================================================

# =====================================================================================================
# completion (Homebrew's site-functions are on FPATH via `brew shellenv`)
# =====================================================================================================
autoload -Uz compinit && compinit -i

# =====================================================================================================
# aliases & functions
# =====================================================================================================
alias ll='ls -lh'
alias la='ls -lAh'
alias sf='defaults write com.apple.finder AppleShowAllFiles -bool true && killall Finder'
alias hf='defaults write com.apple.finder AppleShowAllFiles -bool false && killall Finder'
alias brewery='brew update && brew upgrade && brew cleanup'
alias brew-upgrade='brew upgrade --cask --greedy'

# Removes ALL containers, images, networks and volumes. Asks first.
docker-reset() {
  read -q "?This deletes ALL Docker containers, images, networks and volumes. Continue? [y/N] " || { echo; return 1; }
  echo
  local ids
  ids=$(docker ps -aq)
  [[ -n "$ids" ]] && docker rm -f ${=ids}
  docker system prune -af --volumes
}

# =====================================================================================================
# jenv - https://www.jenv.be/
# =====================================================================================================
command -v jenv >/dev/null && eval "$(jenv init - zsh)"

# =====================================================================================================
# pyenv - https://github.com/pyenv/pyenv
# (python-build finds Homebrew's OpenSSL on its own; no global LDFLAGS/CPPFLAGS needed)
# =====================================================================================================
if command -v pyenv >/dev/null; then
  eval "$(pyenv init - zsh)"
  command -v pyenv-virtualenv-init >/dev/null && eval "$(pyenv virtualenv-init - zsh)"
fi

# =====================================================================================================
# rbenv - https://github.com/rbenv/rbenv
# =====================================================================================================
command -v rbenv >/dev/null && eval "$(rbenv init - zsh)"

# =====================================================================================================
# nvm - https://github.com/nvm-sh/nvm
# =====================================================================================================
if [[ -n "${HOMEBREW_PREFIX:-}" && -s "$HOMEBREW_PREFIX/opt/nvm/nvm.sh" ]]; then
  source "$HOMEBREW_PREFIX/opt/nvm/nvm.sh"
  [[ -s "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" ]] && source "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm"
fi

# =====================================================================================================
# grc - colourised output for common commands
# =====================================================================================================
[[ -n "${HOMEBREW_PREFIX:-}" && -r "$HOMEBREW_PREFIX/etc/grc.zsh" ]] && source "$HOMEBREW_PREFIX/etc/grc.zsh"

# =====================================================================================================
# Kiro shell integration
# =====================================================================================================
[[ "${TERM_PROGRAM:-}" == "kiro" ]] && command -v kiro >/dev/null && source "$(kiro --locate-shell-integration-path zsh)"

# =====================================================================================================
# login banner (set SHOW_BANNER=0 in ~/.zprofile.local to disable)
# =====================================================================================================
_login_banner() {
  local greetings=("Greetings" "Welcome" "Hi")
  local name="${GREETING_NAME:-$USER}"
  echo "${greetings[$(( RANDOM % ${#greetings} + 1 ))]} ${name}..."
  echo "Logged in users:"; who
  echo "Hostname:          $(scutil --get ComputerName 2>/dev/null || hostname -s)"

  local iface ip
  iface=$(route -n get default 2>/dev/null | awk '/interface:/ {print $2}')
  ip=${iface:+$(ipconfig getifaddr "$iface" 2>/dev/null)}
  echo "Internal IP:       ${ip:-none}${iface:+ ($iface)}"

  if ping -c 1 -t 1 1.1.1.1 &>/dev/null; then
    echo "Internet:          Connected"
    echo "External IP:       $(curl -s -m 2 https://ipecho.net/plain || echo unknown)"
  else
    echo "Internet:          Disconnected"
  fi
  echo "Uptime:           $(uptime | sed -E 's/.*up ([^,]*(, *[0-9]+:[0-9]+)?).*/ \1/')"
}
if [[ -o login && "${SHOW_BANNER:-1}" == 1 ]]; then
  _login_banner
fi
unfunction _login_banner

# =====================================================================================================
# git hosting accounts: tokens live in the macOS Keychain, never in a file.
#   1. Map accounts to hosts in ~/.zshrc.local:  GITLAB_HOSTS=(work https://gitlab.com)
#   2. Store each token once:                     token-set gitlab work
#   3. Switch:                                    gitlab-use work   (no args: list accounts)
#   Same for GitHub with GITHUB_HOSTS / token-set github <account> / github-use.
# =====================================================================================================
typeset -gA GITLAB_HOSTS GITHUB_HOSTS

# token-set <gitlab|github> <account>: prompts for the token and stores it in the Keychain.
token-set() {
  local provider="$1" account="$2"
  if [[ "$provider" != (gitlab|github) || -z "$account" ]]; then
    echo "Usage: token-set <gitlab|github> <account>" >&2; return 1
  fi
  # -w as the last option makes `security` prompt, so the token never appears in argv or history.
  security add-generic-password -U -a "$USER" -s "${provider}-token:${account}" \
    -l "${provider} token (${account})" -w
}

# token-rm <gitlab|github> <account>: deletes a stored token.
token-rm() {
  security delete-generic-password -a "$USER" -s "${1}-token:${2}" >/dev/null \
    && echo "Removed ${1} token for '${2}'."
}

_git_account_use() {
  local provider="$1" account="$2" upper="${(U)1}"
  local hosts_var="${upper}_HOSTS"
  local token_var="${upper}_TOKEN" host_var="${upper}_HOST" account_var="${upper}_ACCOUNT"

  if [[ -z "$account" ]]; then
    local -a names=(${(kP)hosts_var})
    echo "${provider} accounts: ${names[*]:-<none, set ${hosts_var} in ~/.zshrc.local>}"
    echo "Active: ${(P)account_var:-none}"
    return 0
  fi

  local key="${hosts_var}[${account}]"
  local host="${(P)key}"
  if [[ -z "$host" ]]; then
    echo "Unknown ${provider} account: ${account} (known: ${(kP)hosts_var})" >&2; return 1
  fi

  local token
  if ! token="$(security find-generic-password -a "$USER" -s "${provider}-token:${account}" -w 2>/dev/null)"; then
    echo "No token in the Keychain for ${provider}/${account}. Run: token-set ${provider} ${account}" >&2; return 1
  fi

  export "${token_var}=${token}" "${host_var}=${host}" "${account_var}=${account}"
  echo "${provider} account: ${account} (${host})"
}

gitlab-use() { _git_account_use gitlab "$1"; }
github-use() { _git_account_use github "$1"; }

_gitlab_use_complete() { compadd -- ${(k)GITLAB_HOSTS}; }
_github_use_complete() { compadd -- ${(k)GITHUB_HOSTS}; }
compdef _gitlab_use_complete gitlab-use
compdef _github_use_complete github-use

# =====================================================================================================
# local overrides (account mappings, personal functions). See dotfiles/.zshrc.local.example
# =====================================================================================================
[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"

# =====================================================================================================
# zsh-syntax-highlighting (must be near the end)
# =====================================================================================================
[[ -n "${HOMEBREW_PREFIX:-}" && -r "$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] \
  && source "$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

# =====================================================================================================
# SDKMAN - THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!
# =====================================================================================================
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
true
