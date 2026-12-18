# =====================================================================================================
# ~/.zprofile: login-shell environment (PATH and exported variables).
# Interactive bits (aliases, prompt, completions, banner) live in ~/.zshrc.
# Machine-specific or private values go in ~/.zprofile.local (untracked).
# =====================================================================================================

# =====================================================================================================
# homebrew (Apple Silicon or Intel)
# =====================================================================================================
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# =====================================================================================================
# PATH
# =====================================================================================================
typeset -U path PATH   # drop duplicate entries
path=(
  "$HOME/.local/bin"                     # Kiro CLI, pipx, user scripts
  "$HOME/.antigravity/antigravity/bin"   # Antigravity
  $path
  /usr/local/sbin
)
path=(${^path}(N-/))   # keep only directories that exist
export PATH

# =====================================================================================================
# language version managers: roots only (initialised in ~/.zshrc)
# =====================================================================================================
export PYENV_ROOT="$HOME/.pyenv"
[[ -d "$PYENV_ROOT/bin" ]] && path=("$PYENV_ROOT/bin" $path)
export NVM_DIR="$HOME/.nvm"
export SDKMAN_DIR="$HOME/.sdkman"

# =====================================================================================================
# maven (uncomment if you use a manually installed Maven)
# =====================================================================================================
# export MAVEN_HOME="$HOME/Development/Tools/apache-maven-3.8.4"
# path+=("$MAVEN_HOME/bin")

# =====================================================================================================
# local overrides (AWS_PROFILE, GREETING_NAME, ...). See dotfiles/.zprofile.local.example
# =====================================================================================================
[[ -r "$HOME/.zprofile.local" ]] && source "$HOME/.zprofile.local"
