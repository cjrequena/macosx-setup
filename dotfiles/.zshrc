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
# (`function` keyword + unalias: safe to re-source over an old alias of the same name)
unalias docker-reset 2>/dev/null
function docker-reset {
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
# tokens & accounts: tokens live in the macOS Keychain, never in a file.
#   1. Register a provider (gitlab and github are built in):  token-provider acme
#   2. Optionally map accounts to hosts in ~/.zshrc.local:    ACME_HOSTS=(personal https://acme.example.com)
#   3. Store each token once:                                  token-set acme personal
#   4. Switch:                                                 acme-use personal   (no args: list accounts)
#   <provider>-use exports <PROVIDER>_TOKEN, <PROVIDER>_ACCOUNT and, if mapped, <PROVIDER>_HOST.
# =====================================================================================================

# Provider names become variable names (ACME_TOKEN), so keep them to [a-z][a-z0-9_]*.
_token_valid_provider() {
  [[ "$1" =~ '^[a-z][a-z0-9_]*$' ]] && return 0
  echo "Invalid provider '$1': use lowercase letters, digits and '_' (e.g. acme, my_corp)." >&2
  return 1
}

# token-provider <name>...: defines <name>-use (with completion) and the <NAME>_HOSTS map.
token-provider() {
  (( $# )) || { echo "Usage: token-provider <name>..." >&2; return 1; }
  local p hosts_var
  for p in "$@"; do
    _token_valid_provider "$p" || return 1
    hosts_var="${(U)p}_HOSTS"
    if [[ "${(Pt)hosts_var}" == array* ]]; then
      # <NAME>_HOSTS was assigned before registering: convert the plain array to a map.
      local -a pairs=("${(@P)hosts_var}")
      unset "$hosts_var"
      typeset -gA "$hosts_var"
      set -A "$hosts_var" "${pairs[@]}"
    elif [[ "${(Pt)hosts_var}" != association* ]]; then
      typeset -gA "$hosts_var"
    fi
    functions[${p}-use]="_token_use ${p} \"\$1\""
    (( $+functions[compdef] )) && compdef _token_use_complete "${p}-use"
  done
}

# token-set <provider> <account>: prompts for the token and stores it in the Keychain.
token-set() {
  local provider="$1" account="$2"
  if [[ -z "$provider" || -z "$account" ]]; then
    echo "Usage: token-set <provider> <account>   (e.g. token-set gitlab work)" >&2; return 1
  fi
  _token_valid_provider "$provider" || return 1
  # -w as the last option makes `security` prompt, so the token never appears in argv or history.
  security add-generic-password -U -a "$USER" -s "${provider}-token:${account}" \
    -l "${provider} token (${account})" -w || return 1
  (( $+functions[${provider}-use] )) || echo "Tip: add 'token-provider ${provider}' to ~/.zshrc.local to get ${provider}-use."
}

# token-rm <provider> <account>: deletes a stored token.
token-rm() {
  if [[ -z "$1" || -z "$2" ]]; then
    echo "Usage: token-rm <provider> <account>" >&2; return 1
  fi
  security delete-generic-password -a "$USER" -s "${1}-token:${2}" >/dev/null \
    && echo "Removed ${1} token for '${2}'."
}

_token_use() {
  local provider="$1" account="$2" upper="${(U)1}"
  local hosts_var="${upper}_HOSTS"
  local token_var="${upper}_TOKEN" host_var="${upper}_HOST" account_var="${upper}_ACCOUNT"

  if [[ -z "$account" ]]; then
    local -a names=(${(kP)hosts_var})
    echo "${provider} accounts: ${names[*]:-<none mapped; set ${hosts_var} in ~/.zshrc.local>}"
    echo "Active: ${(P)account_var:-none}"
    return 0
  fi

  local key="${hosts_var}[${account}]"
  local host="${(P)key}"

  local token
  if ! token="$(security find-generic-password -a "$USER" -s "${provider}-token:${account}" -w 2>/dev/null)"; then
    echo "No token in the Keychain for ${provider}/${account}. Run: token-set ${provider} ${account}" >&2; return 1
  fi

  export "${token_var}=${token}" "${account_var}=${account}"
  if [[ -n "$host" ]]; then
    export "${host_var}=${host}"
    echo "${provider} account: ${account} (${host})"
  else
    unset "$host_var"
    echo "${provider} account: ${account}"
  fi
}

# Completes account names for any <provider>-use command from its <PROVIDER>_HOSTS map.
_token_use_complete() {
  local hosts_var="${(U)${words[1]%-use}}_HOSTS"
  compadd -- ${(kP)hosts_var}
}

token-provider gitlab github

# =====================================================================================================
# AWS profiles: profiles live in ~/.aws/config; AWS_PROFILE picks the active one.
#   Default profile: export AWS_PROFILE=... in ~/.zprofile.local
#   aws-use <profile>   switch (runs `aws sso login` only if the SSO session is missing/expired)
#   aws-use             list profiles (* = active)
#   aws-off             unset AWS_PROFILE
# =====================================================================================================
aws-use() {
  command -v aws >/dev/null || { echo "aws CLI not installed (brew install awscli)" >&2; return 1; }
  local profiles
  profiles="$(aws configure list-profiles 2>/dev/null)"

  if [[ -z "$1" ]]; then
    awk -v a="${AWS_PROFILE:-default}" '{ print ($0 == a ? $0 " *" : $0) }' <<< "$profiles"
    return 0
  fi

  if ! grep -qxF -- "$1" <<< "$profiles"; then
    echo "Unknown AWS profile: $1 (see: aws-use)" >&2; return 1
  fi
  export AWS_PROFILE="$1"

  # Only SSO profiles can log in here; static-key profiles are used as is.
  if [[ -n "$(aws configure get sso_session 2>/dev/null)$(aws configure get sso_start_url 2>/dev/null)" ]]; then
    aws sts get-caller-identity >/dev/null 2>&1 || aws sso login || return 1
  fi
  echo "AWS profile: $AWS_PROFILE"
}

aws-off() { unset AWS_PROFILE; echo "AWS_PROFILE cleared"; }

_aws_use_complete() { compadd -- ${(f)"$(aws configure list-profiles 2>/dev/null)"}; }
compdef _aws_use_complete aws-use

# =====================================================================================================
# right prompt: gitlab:<account> github:<account> aws:<profile>
#   A segment appears only while its account/profile is active (gitlab-use, github-use, aws-use).
#   gitlab is magenta, github blue, aws yellow (red when the profile name contains "prod").
#   prompt-seg                    show which segments are on/off
#   prompt-seg <segment> on|off   show/hide one (gitlab, github, aws, or all); no on|off toggles it
#   Starting state: SHOW_GITLAB_PROMPT / SHOW_GITHUB_PROMPT / SHOW_AWS_PROMPT=0 in ~/.zprofile.local,
#   or a prompt-seg call in ~/.zshrc.local. Set your own RPROMPT in ~/.zshrc.local to replace it all.
# =====================================================================================================
_prompt_seg_init() {
  typeset -gA PROMPT_SEG=(
    gitlab "${SHOW_GITLAB_PROMPT:-1}"
    github "${SHOW_GITHUB_PROMPT:-1}"
    aws    "${SHOW_AWS_PROMPT:-1}"
  )
}
_prompt_seg_init
setopt prompt_subst

_rprompt() {
  local -a out
  [[ "${PROMPT_SEG[gitlab]}" == 1 && -n "${GITLAB_ACCOUNT:-}" ]] && out+=("%F{magenta}gitlab:${GITLAB_ACCOUNT}%f")
  [[ "${PROMPT_SEG[github]}" == 1 && -n "${GITHUB_ACCOUNT:-}" ]] && out+=("%F{blue}github:${GITHUB_ACCOUNT}%f")
  if [[ "${PROMPT_SEG[aws]}" == 1 && -n "${AWS_PROFILE:-}" ]]; then
    if [[ "$AWS_PROFILE" == *prod* ]]; then out+=("%F{red}aws:${AWS_PROFILE}%f")
    else out+=("%F{yellow}aws:${AWS_PROFILE}%f"); fi
  fi
  print -n "${(j: :)out}"
}
RPROMPT='$(_rprompt)'

prompt-seg() {
  local seg="$1" state="$2" s
  # Shells that copy functions but not variables (e.g. Claude Code's `!`) lose PROMPT_SEG.
  [[ ${(t)PROMPT_SEG} == association* ]] || _prompt_seg_init
  if [[ -z "$seg" ]]; then
    for s in gitlab github aws; do
      [[ "${PROMPT_SEG[$s]}" == 1 ]] && echo "$s: on" || echo "$s: off"
    done
    return 0
  fi
  case "$seg" in
    gitlab|github|aws|all) ;;
    *) echo "Unknown segment: $seg (gitlab, github, aws, all)" >&2; return 1 ;;
  esac
  case "$state" in
    on)  state=1 ;;
    off) state=0 ;;
    "")  [[ "$seg" == all ]] && { echo "Usage: prompt-seg all on|off" >&2; return 1; }
         [[ "${PROMPT_SEG[$seg]}" == 1 ]] && state=0 || state=1 ;;
    *)   echo "Usage: prompt-seg [gitlab|github|aws|all] [on|off]" >&2; return 1 ;;
  esac
  if [[ "$seg" == all ]]; then
    for s in gitlab github aws; do PROMPT_SEG[$s]=$state; done
  else
    PROMPT_SEG[$seg]=$state
  fi
}

_prompt_seg_complete() {
  if (( CURRENT == 2 )); then compadd gitlab github aws all; else compadd on off; fi
}
compdef _prompt_seg_complete prompt-seg

# =====================================================================================================
# local overrides (token providers, account mappings, personal functions). See dotfiles/.zshrc.local.example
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
