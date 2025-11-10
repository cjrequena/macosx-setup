# 🍎 macOS Provisioning Setup

This repository provides an automated provisioning system for macOS using **Homebrew**, **Ansible**, and custom shell scripts.  
It handles setup tasks like hostname configuration, package installation, and environment initialization — all in one go.

---

## 🚀 Features

- ✅ Automatic **Homebrew** installation (if missing)
- ✅ **Ansible** installation and playbook execution
- ✅ Custom **hostname** configuration
- ✅ Automatic permission fixes for provisioning scripts
- ✅ Auto-copy and activation of `.bash_profile` and `.zprofile`
- ✅ **Full logging** for every run (under `./logs`)
- ✅ Clear, color-coded progress messages for easy tracking

---

## 📦 Prerequisites

- macOS (tested on macOS Ventura & Sonoma)
- Internet connection (for Homebrew & Ansible installation)
- Admin privileges (`sudo` access)

---

## ⚙️ Structure Overview

```
.
├── provision/
│   ├── ansible/
│   │   └── playbook.yml
│   └── shell/
│       ├── install_ansible.sh
│       ├── install_brew.sh
│       └── set_hostname.sh
├── .bash_profile
├── .zprofile
├── setup.sh                # Main provisioning script
└── logs/                   # Auto-created folder for logs
```

---

## 🧠 How It Works

The main script (`setup.sh`) performs the following steps:

1. **Make all provisioning scripts executable**
2. **Set the system hostname**
3. **Install Homebrew**
4. **Install Ansible**
5. **Run your Ansible playbook**
6. **Copy & load shell profiles**

All output is streamed both to your terminal and to a timestamped log file in `./logs`.

---

## 🧰 Usage

### 1. Clone the repository

```bash
git clone https://github.com/<your-username>/<your-repo>.git
cd <your-repo>
```

### 2. Make the setup script executable

```bash
chmod +x setup.sh
```

### 3. Run the provisioning script

```bash
./setup.sh
```

You’ll be prompted for your password when `sudo` is required (e.g., setting hostname).

---

## 📄 Logs

Every run generates a timestamped log file in the `logs/` directory, for example:

```
logs/provision_20251110_145302.log
```

This file captures **everything** the script outputs, making it perfect for troubleshooting or audit purposes.

---

## 🧹 Post-Setup

After the setup completes:

- Restart your terminal **or** run:
  ```bash
  source ~/.zprofile
  ```
- Verify your hostname:
  ```bash
  scutil --get HostName
  ```
- Test Ansible:
  ```bash
  ansible --version
  ```

---

## ⚠️ Notes & Best Practices

- Always review and customize the scripts under `provision/shell/` before running them in production.
- The hostname (`aries-macbook` by default) can be changed in `provision/shell/set_hostname.sh`.
- If you want to extend the setup, simply add new shell scripts or Ansible roles.

---

## 🧩 Customization Ideas

- Add a **brew bundle** (`Brewfile`) for bulk package installs.
- Extend the **Ansible playbook** for developer tools, dotfiles, or configs.
- Add **post-install hooks** for SSH keys, VS Code extensions, etc.

---

## 🏁 Example Output

Example of the colorized terminal feedback:

```
========== Installing Homebrew ==========
ℹ️  Homebrew not found. Installing Homebrew...
✅ Homebrew installed successfully.

========== Running Ansible playbook ==========
✅ Ansible playbook executed successfully.

✅ Your macOS environment has been configured successfully!
ℹ️  Log file saved to: logs/provision_20251110_145302.log
```
