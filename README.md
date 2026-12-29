# 🍎 macOS Provisioning Setup

[![lint](https://github.com/cjrequena/macosx-setup/actions/workflows/lint.yml/badge.svg)](https://github.com/cjrequena/macosx-setup/actions/workflows/lint.yml)

Automated, repeatable setup for a macOS workstation using **Homebrew**, **Ansible** and a few shell scripts.
One command sets the hostname, installs Homebrew, Ansible and every app and CLI tool, then links your zsh dotfiles.

- **Idempotent**: every step can be run again safely. Things already done are skipped.
- **One list of packages**: everything installed lives in `provision/ansible/vars/packages.yml`.
- **No secrets in git**: private values go in untracked `*.local` files, and tokens go in the macOS Keychain.
- **Logged**: every run is saved to `logs/provision_<timestamp>.log`.

Tested on **macOS 26 (Apple Silicon)**. Intel Macs work too (Homebrew under `/usr/local`).

---

## 📑 Contents

1. [Step-by-step setup](#-step-by-step-setup)
2. [What `setup.sh` does](#-what-setupsh-does)
3. [Options and make targets](#-options-and-make-targets)
4. [Project structure](#-project-structure)
5. [Managing packages](#-managing-packages)
6. [Shell configuration](#-shell-configuration)
7. [Accounts and tokens](#-accounts-and-tokens)
8. [AWS profiles](#-aws-profiles)
9. [Right prompt](#-right-prompt)
10. [Keeping things up to date](#-keeping-things-up-to-date)
11. [Troubleshooting](#-troubleshooting)
12. [Development](#-development)

---

## 🧭 Step-by-step setup

### Step 0: Before you start

You need:

- A Mac running macOS 14 or later, signed in with an **administrator** account (you'll need `sudo`).
- An internet connection. The full run downloads several GB of apps.
- About **30–60 minutes**, mostly unattended.

On a Mac you already use, it's worth doing this first:

- Back up with Time Machine.
- Note any custom lines in `~/.zshrc` and `~/.zprofile`. They'll be backed up automatically, but you'll want to move anything you need into the `*.local` files afterwards (see [Step 7](#step-7-add-your-private-settings)).

### Step 1: Install the Xcode Command Line Tools

A brand-new Mac has no `git`. Open **Terminal** (Applications → Utilities) and run:

```bash
xcode-select --install
```

Click **Install** in the dialog and wait for it to finish (around 5–10 minutes). Check it worked:

```bash
xcode-select -p     # → /Library/Developer/CommandLineTools
git --version
```

> If the tools are already installed, the command says so and you can move on.

### Step 2: Clone the repository

```bash
mkdir -p ~/Development && cd ~/Development
git clone https://github.com/cjrequena/macosx-setup.git
cd macosx-setup
```

### Step 3: Review and customise (optional but recommended)

Take a couple of minutes to decide what this Mac should get:

| What | Where | Notes |
|---|---|---|
| Apps (casks) and CLI tools (formulae) | `provision/ansible/vars/packages.yml` | Comment out or delete anything you don't want. |
| Hostname | `--hostname NAME` flag, or `MAC_HOSTNAME` | If you give neither, you'll be prompted. The default is the current name. |
| Shell aliases and tools | `dotfiles/.zshrc` | Shared across your Macs. |

See [Managing packages](#-managing-packages) for how to check a package name.

### Step 4: Run the setup

```bash
./setup.sh --hostname my-macbook
```

Or run `./setup.sh` and type the hostname when asked. Use `--skip-hostname` to leave it unchanged.

**What to expect while it runs:**

1. **Password prompt**, once at the start. It's kept alive for the rest of the run.
2. **Homebrew** installs non-interactively (first run only).
3. **Ansible** installs, plus the `community.general` collection.
4. **The playbook** installs all formulae, then all casks. This is the long part.
   - Some casks may ask for your password again, or open a macOS dialog.
5. **SDKMAN** is installed into `~/.sdkman` (first run only).
6. **Dotfiles** are symlinked into your home folder. Existing files are renamed to `<file>.bak.<timestamp>`.

When it finishes you'll see `Provisioning complete 🎉` and the path to the log file.

> 💡 **Want to preview first?** `./setup.sh --skip-hostname --check` installs Homebrew and Ansible if needed, then runs the playbook in dry-run mode. It shows which packages *would* be installed, without installing them.

### Step 5: Approve system extensions

Some apps need you to allow them before they work. Open **System Settings → Privacy & Security** and click **Allow** for any blocked software, then open the app once:

- **Docker Desktop**: open it, accept the terms, and let it install its helper.
- **VirtualBox**: allow the Oracle system extension (may require a restart).
- **GPG Suite**, **ProtonVPN**, **Alfred**: grant the permissions they ask for on first launch.

If a cask failed because it was blocked, approve it and re-run just the playbook:

```bash
./setup.sh --only playbook
```

### Step 6: Open a new terminal

The new shell configuration loads in new terminal windows. Open one, or reload in place:

```bash
exec zsh -l
```

You should see the login banner (greeting, IP addresses, uptime).

### Step 7: Add your private settings

The first `dotfiles` run created two **untracked** files from templates. Edit them:

**`~/.zprofile.local`**: environment values specific to this machine:

```zsh
export AWS_PROFILE=my-profile  # default AWS profile for new shells
export GREETING_NAME="Your Name"
# export SHOW_BANNER=0        # turn off the login banner
# SHOW_GITHUB_PROMPT=0        # hide a right-prompt segment (also SHOW_GITLAB_PROMPT, SHOW_AWS_PROMPT)
```

**`~/.zshrc.local`**: personal interactive config, such as your token accounts:

```zsh
GITLAB_HOSTS=(
  work      "https://gitlab.com"
)
GITHUB_HOSTS=(
  personal  "https://github.com"
)

# Any other service (optional): see "Accounts and tokens" below
token-provider acme
ACME_HOSTS=(
  personal  "https://acme.example.com"
)
```

If you had a previous `~/.zshrc`, look in `~/.zshrc.bak.<timestamp>` and move anything you still need into `~/.zshrc.local`. **Don't copy tokens.** Store them in the Keychain instead (next step).

### Step 8: Store your tokens in the Keychain

For each account, run this once. It asks you to paste the token and stores it in the macOS Keychain:

```bash
token-set gitlab work
token-set github personal
token-set acme personal
```

Then switch accounts whenever you need to:

```bash
gitlab-use work       # exports GITLAB_TOKEN / GITLAB_HOST
github-use            # with no argument: lists accounts and shows the active one
acme-use personal     # exports ACME_TOKEN / ACME_HOST
```

The first time a token is read, macOS may ask to allow access. Choose **Always Allow**.
More details are in [Accounts and tokens](#-accounts-and-tokens).

> 🔐 Once everything works, delete any `~/.zshrc.bak.*` file that contains tokens in plain text.

**AWS:** profiles come from `~/.aws/config` (create them with `aws configure sso`). Switch with `aws-use <profile>`. See [AWS profiles](#-aws-profiles).

### Step 9: Set up language runtimes

The version managers are installed, but no language versions yet. Install the ones you use:

```bash
# Python (pyenv)
pyenv install 3.13
pyenv global 3.13

# Node.js (nvm)
mkdir -p ~/.nvm
nvm install --lts
nvm alias default 'lts/*'

# Ruby (rbenv)
rbenv install 3.4.1
rbenv global 3.4.1

# Java, Maven, Gradle (SDKMAN, installed by the `sdkman` step)
sdk install java
sdk install maven
sdk install gradle
# optional: let jenv manage SDKMAN's JDKs
jenv add ~/.sdkman/candidates/java/current
```

> Use `pyenv install --list`, `nvm ls-remote --lts`, `rbenv install --list` and `sdk list java` to see available versions.

### Step 10: Configure git and SSH

These are personal, so they're not automated:

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
git config --global init.defaultBranch main
git lfs install

ssh-keygen -t ed25519 -C "you@example.com"
ssh-add --apple-use-keychain ~/.ssh/id_ed25519
pbcopy < ~/.ssh/id_ed25519.pub      # then paste it into GitHub / GitLab → SSH keys
```

### Step 11: Verify

```bash
scutil --get ComputerName           # your hostname
brew doctor                         # "Your system is ready to brew."
ansible --version
python --version && node --version && ruby --version && java -version
make check                          # dry run should report nothing left to install
time zsh -i -c exit                 # shell startup should be well under 2s
```

✅ Done. Your Mac is set up.

---

## 🧠 What `setup.sh` does

`setup.sh` runs these steps in order. Every step is safe to run again.

| Step | Script | What it does |
|---|---|---|
| `hostname` | `provision/shell/set_hostname.sh` | Sets ComputerName, HostName and LocalHostName (cleaned up to letters, digits and `-`), then flushes the DNS cache. Skips if already set. |
| `brew` | `provision/shell/install_brew.sh` | Installs the Xcode Command Line Tools and Homebrew (non-interactive), puts `brew` on PATH, runs `brew update`. |
| `ansible` | `provision/shell/install_ansible.sh` | Installs Ansible and the Galaxy collections in `provision/ansible/requirements.yml`. |
| `playbook` | `provision/ansible/playbook.yml` | Installs every formula and cask in `provision/ansible/vars/packages.yml`. Only upgrades when you pass `--upgrade`. |
| `sdkman` | `provision/shell/install_sdkman.sh` | Installs [SDKMAN](https://sdkman.io) into `~/.sdkman` with Homebrew's bash (the installer needs bash 4+). It doesn't edit your rc files, because `.zshrc` already loads SDKMAN. Skips if already installed. |
| `dotfiles` | `provision/shell/link_dotfiles.sh` | Symlinks `dotfiles/*` into `$HOME`, backing up existing files. Creates `*.local` files from templates if missing. |

---

## 🎛 Options and make targets

```text
./setup.sh [options]

  --hostname NAME     Hostname to set (default: prompt, or $MAC_HOSTNAME)
  --skip-hostname     Don't touch the hostname
  --only STEP[,STEP]  Run only the given step(s)
  --skip STEP[,STEP]  Skip the given step(s)
  --upgrade           Upgrade all Homebrew packages during the playbook step
  --check             Run the playbook in --check --diff mode (no changes)
  -y, --yes           Don't ask for confirmation
  -h, --help          Show this help

Steps: hostname, brew, ansible, playbook, sdkman, dotfiles
```

Examples:

```bash
./setup.sh --hostname aries-macbook       # full run with a fixed hostname
./setup.sh --skip-hostname                # everything except the hostname
./setup.sh --only playbook                # just install missing packages
./setup.sh --only playbook --upgrade      # install missing packages and upgrade all
./setup.sh --only dotfiles                # just (re)link dotfiles
./setup.sh --skip hostname,dotfiles       # skip several steps
```

| Make target | Description |
|---|---|
| `make help` | List targets |
| `make setup` | Full provisioning (`./setup.sh`) |
| `make check` | Dry-run the playbook, showing what would change |
| `make upgrade` | Install missing packages and upgrade everything |
| `make dotfiles` | Link dotfiles into `$HOME` |
| `make deps` | Install lint tools (`shellcheck`, `ansible-lint`) |
| `make lint` | shellcheck + `zsh -n` + ansible-lint + playbook syntax check |

---

## ⚙️ Project structure

```text
.
├── setup.sh                      # Entry point: flags, logging, step runner
├── Makefile                      # Shortcuts: setup, check, upgrade, lint
├── lib/
│   └── common.sh                 # Shared colors, logging and Homebrew helpers
├── provision/
│   ├── shell/
│   │   ├── set_hostname.sh
│   │   ├── install_brew.sh
│   │   ├── install_ansible.sh
│   │   ├── install_sdkman.sh
│   │   └── link_dotfiles.sh
│   └── ansible/
│       ├── ansible.cfg
│       ├── inventory.ini         # localhost, local connection
│       ├── requirements.yml      # community.general
│       ├── playbook.yml
│       └── vars/
│           └── packages.yml      # ← the list of everything installed
├── dotfiles/
│   ├── .zprofile                 # Login env: Homebrew, PATH, tool roots
│   ├── .zshrc                    # Interactive: aliases, version managers, accounts, banner
│   ├── .zprofile.local.example   # Template → ~/.zprofile.local (untracked)
│   └── .zshrc.local.example      # Template → ~/.zshrc.local (untracked)
├── .github/workflows/lint.yml    # CI: shellcheck, zsh syntax, ansible-lint
└── logs/                         # Run logs (git-ignored)
```

---

## 📦 Managing packages

Everything Homebrew installs is listed in **`provision/ansible/vars/packages.yml`**:

- `brew_cask_packages`: GUI apps (`brew install --cask …`)
- `brew_packages`: CLI tools (`brew install …`)

**Adding a package:**

```bash
brew search <word>                  # find the exact name
brew info --cask <name>             # make sure it exists and isn't deprecated or disabled
brew info <name>                    # same, for formulae
```

Add the name to the right list, then:

```bash
make check                          # preview
./setup.sh --only playbook          # install
```

**Removing a package:** delete it from the list. The playbook doesn't uninstall anything, so run `brew uninstall [--cask] <name>` yourself.

**Only casks or only formulae:** use Ansible tags:

```bash
ANSIBLE_CONFIG=provision/ansible/ansible.cfg \
  ansible-playbook -i provision/ansible/inventory.ini provision/ansible/playbook.yml --tags casks
```

Available tags: `formulae`, `casks`, `upgrade`.

---

## 🐚 Shell configuration

The dotfiles are **symlinked**, not copied. Editing `~/.zshrc` edits `dotfiles/.zshrc` in this repo, so you can commit the change and pull it on your other Macs.

| File | Loaded by | Contains |
|---|---|---|
| `~/.zprofile` | Login shells | Homebrew `shellenv`, PATH (`~/.local/bin`, Antigravity), `PYENV_ROOT` / `NVM_DIR` / `SDKMAN_DIR`, then `~/.zprofile.local` |
| `~/.zshrc` | Interactive shells | Completion, aliases, version managers, git account switching, login banner, then `~/.zshrc.local`, zsh-syntax-highlighting, SDKMAN |
| `~/.zprofile.local` | `.zprofile` | Your machine-specific exports (**untracked**) |
| `~/.zshrc.local` | `.zshrc` | Your personal interactive config (**untracked**) |

**Aliases and functions**

| Command | Does |
|---|---|
| `ll` / `la` | Long listing / long listing including hidden files |
| `sf` / `hf` | Show / hide hidden files in Finder |
| `brewery` | `brew update && brew upgrade && brew cleanup` |
| `brew-upgrade` | Upgrade all casks, including apps that update themselves |
| `docker-reset` | Deletes **all** Docker containers, images, networks and volumes (asks first) |
| `token-set` / `token-rm` | Store / delete a token in the Keychain |
| `token-provider <name>` | Register a token provider, creating `<name>-use` |
| `gitlab-use` / `github-use` / `<name>-use` | Switch the active account for a provider |
| `aws-use [profile]` / `aws-off` | Switch / clear `AWS_PROFILE` (logs in to SSO if needed) |
| `prompt-seg [segment] [on\|off]` | Show / hide / toggle a right-prompt segment (`gitlab`, `github`, `aws`, `all`) |

---

## 🔐 Accounts and tokens

Tokens are **never** saved in a file. They live in the macOS Keychain and are read only when you switch accounts.

| Piece | Where | Tracked in git? |
|---|---|---|
| `token-provider`, `token-set`, `token-rm`, `<provider>-use` functions | `dotfiles/.zshrc` | ✅ yes |
| Extra providers (`token-provider acme`) and account → host maps (`GITLAB_HOSTS`, `ACME_HOSTS`, …) | `~/.zshrc.local` | ❌ no |
| Tokens | macOS Keychain (`<provider>-token:<account>`) | ❌ no |

```bash
token-set gitlab work       # store (asks for the token; never in history or argv)
gitlab-use work             # export GITLAB_TOKEN, GITLAB_HOST, GITLAB_ACCOUNT
gitlab-use                  # list accounts and show the active one
token-rm gitlab work        # delete the stored token
```

`github-use` works the same way and exports `GITHUB_TOKEN`, `GITHUB_HOST` and `GITHUB_ACCOUNT`. Account names tab-complete. The active GitLab and GitHub accounts show on the [right prompt](#-right-prompt).

**Adding another provider.** `gitlab` and `github` are built in. For anything else, e.g. an `ACME_TOKEN`, add this to `~/.zshrc.local`:

```zsh
token-provider acme                              # creates acme-use (lowercase letters, digits, _)
ACME_HOSTS=(personal "https://acme.example.com") # optional: also export ACME_HOST
```

Open a new shell, then:

```bash
token-set acme personal     # store the token
acme-use personal           # export ACME_TOKEN, ACME_ACCOUNT (and ACME_HOST if mapped)
```

Without a `<PROVIDER>_HOSTS` entry, `<provider>-use <account>` still works if the token exists. It exports the token and account but no host.
You can also view or edit stored tokens in the **Keychain Access** app (search for `-token:`).

### Working with the Keychain (`security`)

[`security`](https://ss64.com/mac/security.html) is the built-in macOS command-line tool for the Keychain. `token-set`, `token-rm` and `<provider>-use` call it for you, but it's handy for checking or fixing things by hand.

Each token is a **generic password** in your **login** keychain:

| Field | Flag | Value used by this repo |
|---|---|---|
| Account | `-a` | your macOS user (`$USER`) |
| Service | `-s` | `<provider>-token:<account>`, e.g. `gitlab-token:work` |
| Label | `-l` | `<provider> token (<account>)` (the name shown in Keychain Access) |
| Password | `-w` | the token |

**Useful commands**

```bash
# List every token stored by this repo (names only, never values)
security dump-keychain | grep -oE '"svce"<blob>="[a-z][a-z0-9_]*-token:[^"]*"' | cut -d'"' -f4 | sort

# Check one exists (shows attributes, NOT the token)
security find-generic-password -a "$USER" -s "gitlab-token:work"

# Add or replace a token: -U updates if it exists; -w last = prompt, so it stays out of history
security add-generic-password -U -a "$USER" -s "gitlab-token:work" -l "gitlab token (work)" -w

# Delete a token
security delete-generic-password -a "$USER" -s "gitlab-token:work"

# Print the token itself (careful: it ends up on screen and in your scrollback)
security find-generic-password -a "$USER" -s "gitlab-token:work" -w
```

**Check that a token actually works.** These call the API and print only your username:

```bash
gitlab-use work   && curl -s -H "PRIVATE-TOKEN: $GITLAB_TOKEN" "$GITLAB_HOST/api/v4/user" | jq -r '.username // .message'
github-use personal && curl -s -H "Authorization: Bearer $GITHUB_TOKEN" https://api.github.com/user | jq -r '.login // .message'
```

`401 Unauthorized` means the token is wrong, expired or revoked. Store a new one with `token-set`.

> ⚠️ Never pass the token as a value after `-w` (`-w glpat-…`). It would be saved in your shell history and be visible to other processes. Keychain items stay on this Mac: they don't sync to other Macs or go into git.

---

## ☁️ AWS profiles

AWS profiles live in `~/.aws/config` (not in this repo), and `AWS_PROFILE` picks the active one. Prefer IAM Identity Center (SSO) profiles: the CLI caches short-lived tokens in `~/.aws/sso/cache`, so there are no long-lived keys on disk.

| Piece | Where | Tracked in git? |
|---|---|---|
| `aws-use`, `aws-off`, prompt segment | `dotfiles/.zshrc` | ✅ yes |
| Default profile (`export AWS_PROFILE=…`) | `~/.zprofile.local` | ❌ no |
| Profiles and SSO settings | `~/.aws/config` | ❌ no |

```bash
aws-use                     # list profiles, * marks the active one
aws-use my-prod             # switch (tab-completes); runs `aws sso login` only if the session expired
aws-off                     # unset AWS_PROFILE
aws s3 ls --profile other   # one-off command without switching
AWS_PROFILE=other terraform plan
```

The right side of the prompt shows the active profile: yellow `aws:<profile>`, or **red** when the name contains `prod`. See [Right prompt](#-right-prompt) to hide it.

**Fewer logins:** if your profiles share one `[sso-session <name>]` block in `~/.aws/config`, a single `aws sso login` covers all of them. Older configs repeat `sso_start_url` in every profile. Run `aws configure sso` to switch to the shared format.

**Static keys:** if a service only gives you access keys, don't put them in `~/.aws/credentials` in plain text. Use [`aws-vault`](https://github.com/99designs/aws-vault), or a `credential_process` that reads them from the Keychain.

---

## 🧷 Right prompt

The right side of the prompt shows which accounts are active, so you can see where a command will go before you run it:

```
~/projects/api %                gitlab:work github:personal aws:dev-account
```

| Segment | Shown after | Color |
|---|---|---|
| `gitlab:<account>` | `gitlab-use <account>` (`GITLAB_ACCOUNT`) | magenta |
| `github:<account>` | `github-use <account>` (`GITHUB_ACCOUNT`) | blue |
| `aws:<profile>` | `aws-use <profile>` (`AWS_PROFILE`) | yellow, **red** if the name contains `prod` |

A segment appears only while its account or profile is set. Hiding a segment changes only the label. The token, account and profile stay active.

```bash
prompt-seg                  # show which segments are on/off
prompt-seg github off       # hide one segment
prompt-seg github on        # show it again
prompt-seg aws              # no on/off: toggle it
prompt-seg all off          # hide everything (all needs on/off)
```

`prompt-seg` lasts for the current shell. To choose what new shells show:

| Where | How |
|---|---|
| `~/.zprofile.local` | `SHOW_GITLAB_PROMPT=0`, `SHOW_GITHUB_PROMPT=0`, `SHOW_AWS_PROMPT=0` |
| `~/.zshrc.local` | a `prompt-seg github off` line, or your own `RPROMPT='…'` to replace the whole right prompt |

---

## 🔄 Keeping things up to date

| Task | Command |
|---|---|
| Upgrade all formulae and casks | `make upgrade` (or `brewery` + `brew-upgrade` from any shell) |
| Pull config changes from another Mac | `git pull && ./setup.sh --skip-hostname` |
| See what's missing on this Mac | `make check` |
| Clean up old versions | `brew cleanup` |

**Setting up a second Mac:** follow the [step-by-step setup](#-step-by-step-setup). Your dotfiles and package list come from git. Recreate `~/.zprofile.local` and `~/.zshrc.local`, and run `token-set` again, because Keychain items don't sync between Macs.

---

## 🛠 Troubleshooting

| Problem | Fix |
|---|---|
| `git: command not found` on a new Mac | Run `xcode-select --install` first ([Step 1](#step-1-install-the-xcode-command-line-tools)). |
| `brew: command not found` right after install | Open a new terminal, or run `eval "$(/opt/homebrew/bin/brew shellenv)"`. |
| A cask fails with "No Cask with this name" or "disabled" | It was renamed or removed upstream. Run `brew info --cask <name>` and update `vars/packages.yml`. |
| A cask fails with "It seems there is already an App at ..." | The app was installed outside Homebrew. The playbook adopts such apps (`--adopt`). If adopting needs `sudo` (error mentions `chgrp ... admin`), run `brew install --cask --adopt <name>` once in a terminal, then run `./setup.sh --only playbook` again. |
| A cask fails on a security prompt | Approve it in System Settings → Privacy & Security, then run `./setup.sh --only playbook`. |
| Playbook fails on one package and stops | Check the newest file in `logs/`. Fix or remove the package, then run the playbook step again. Packages already installed are skipped. |
| `<provider>-use`: "No token in the Keychain" | Run `token-set <provider> <account>`. |
| `acme-use: command not found` | Add `token-provider acme` to `~/.zshrc.local` and open a new shell. |
| `<provider>-use` shows no host | Add the account to `<PROVIDER>_HOSTS` in `~/.zshrc.local`. |
| `aws-use`: "Unknown AWS profile" | Check `aws configure list-profiles`. Add the profile with `aws configure sso`. |
| AWS commands fail with an expired token | Run `aws sso login` (or `aws-use <profile>` again). |
| Keychain keeps asking for permission | Click **Always Allow** when asked. |
| My old shell config disappeared | It was moved to `~/.zshrc.bak.<timestamp>` / `~/.zprofile.bak.<timestamp>`. |
| Shell starts slowly | Run `time zsh -i -c exit`. Try `SHOW_BANNER=0` in `~/.zprofile.local`, since the banner does a quick network check. |
| Undo the dotfile links | `rm ~/.zshrc ~/.zprofile` and rename your `.bak.<timestamp>` files back. |

---

## 🧪 Development

```bash
make deps     # install shellcheck + ansible-lint
make lint     # run all checks (same as CI)
make check    # playbook dry run against this Mac
```

CI (`.github/workflows/lint.yml`) runs shellcheck and zsh syntax checks on Ubuntu, and ansible-lint plus a playbook syntax check on macOS, for every push to `master` and every pull request.

Conventions:

- Shell scripts use `#!/usr/bin/env bash` and `set -euo pipefail`, and source `lib/common.sh` for logging (`info`, `success`, `warn`, `error`, `die`).
- Every step must be idempotent: check before changing anything.
- Never commit secrets. `*.local` is git-ignored for this reason.

---

## 📄 License

[MIT](LICENSE)
