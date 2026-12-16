# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Purpose

Personal dotfiles repository for modern macOS development environment. Manages configuration for shell (zsh), editor (Vim), terminal (iTerm2), git, and development tools. Uses XDG Base Directory specification where supported.

## Setup & Installation

### Initial Setup
```bash
# Automated setup (recommended)
./setup.sh          # Interactive mode
./setup.sh -y       # Non-interactive mode

# Manual Brewfile management
brew bundle install --file=Brewfile    # Install packages
brew bundle check                      # Verify installation
brew bundle dump --force               # Update Brewfile from installed packages

# Shortcut to update and push Brewfile
./scripts/brewdump
```

The `setup.sh` script is idempotent and safe to run multiple times. It:
- Installs Homebrew (if needed)
- Installs packages from Brewfile
- Creates symlinks for dotfiles (backs up existing files)
- Installs Vim plugins via vim-plug
- Installs oh-my-zsh (if needed)
- Optionally applies macOS preferences

### Symlink Structure
- Traditional dotfiles: `~/.zshrc`, `~/.vimrc`, `~/.tmux.conf`, `~/.gemrc`, `~/.terraformrc`
- XDG-compliant: `~/.config/git/`, `~/.config/starship.toml`
- Claude Code global: `claude-global/*` → `~/.claude/*` (CLAUDE.md, commands/, agents/, statusline-command.sh, notify.sh, cc-tab-status.sh)
- **Not managed here:** `~/.claude/settings.json`, `~/.claude/hooks/`, `~/.claude/skills/`, and `~/.claude/plugins/`. These are machine-local — a plain file/directory on some machines, a symlink into a separate repo on others. `setup.sh` never creates or overwrites them.

## Key Architecture

### Shell Configuration (.zshrc)
- Uses **oh-my-zsh** with built-in plugins: brew, git, docker, docker-compose, golang, jsontools, macos, colored-man-pages, colorize, common-aliases, copyfile, copypath, encode64, rsync, ssh-agent, urltools
- Uses **custom oh-my-zsh plugins** (installed by setup.sh with version pinning):
  - **fzf-tab**: Fuzzy completion for all commands
  - **zsh-autosuggestions**: Command suggestions from history
  - **zsh-syntax-highlighting**: Real-time syntax validation (must be last plugin)
  - **Version pinning**: Plugins are pinned to specific commits in `zsh-plugin-versions.txt` for security and reproducibility
  - **Security model**: Manual review required before updates (prevents supply chain attacks)
- Uses **Starship** for modern cross-shell prompt (replaces oh-my-zsh themes)
- Uses **zoxide** for smart directory navigation (`z` command)
- Loads custom aliases from `aliases.sh`
- Loads secrets from `~/.secrets.sh` (if exists)
- Automatically loads nvm if installed at `~/.nvm/`
- Sets up SSH keychain loading and Docker Desktop integration
- Targets Apple Silicon (ARM64) only

### Starship Prompt (.config/starship.toml)
- Custom format showing: timestamp, username, hostname, directory, git info, command duration, exit status
- Configured to show full date/time (`%F %T`) and exit codes on command failure

### Vim Configuration (.vimrc)
Uses **vim-plug** for plugin management. Install/update plugins with:
```bash
vim +PlugInstall +qall    # Install
vim +PlugUpdate +qall     # Update
vim +PlugClean +qall      # Remove unused
```

**Key bindings:**
- `Ctrl-t`: Toggle NERDTree
- `Ctrl-p`: FZF file finder
- `Ctrl-b`: FZF buffer switcher
- `Ctrl-f`: FZF ripgrep search
- `gcc`: Toggle comment (vim-commentary)
- `F6`: Toggle paste mode

**Plugins:** vim-sensible, vim-fugitive, vim-commentary, vim-surround, vim-gitgutter, fzf.vim, ale, nerdtree, vim-airline, vim-airline-themes

### Git Configuration (.config/git/)
- `config`: Custom aliases and settings
- `helpers`: Shell functions for pretty git log/branch formatting
- `ignore`: Global gitignore patterns

**Notable git aliases:**
- `git l`: Pretty formatted log
- `git b`: Pretty formatted branches
- `git bs`: Branches sorted by commit date
- `git hp`: Show head commit with diff

### Custom Aliases (aliases.sh)
Modern CLI tools and shortcuts. Only includes aliases not provided by oh-my-zsh plugins.
- `b`, `bcat`: bat (better cat with syntax highlighting)
- `awsv`, `awsl`, `awse`: aws-vault shortcuts
- `brewup`: Update and cleanup Homebrew
- `reload`: Reload zsh configuration
- Various utilities: `myip`, `localip`, `ports`, `weather`

### Utility Scripts (scripts/)
- `brewdump`: Updates Brewfile from installed packages, commits, and pushes to git (repo-specific)
- `update-zsh-plugins`: Updates custom oh-my-zsh plugins with security review (repo-specific)
  - Fetches latest commits from plugin repositories
  - Shows changelog and diff for each available update
  - Prompts for approval before updating
  - Updates `zsh-plugin-versions.txt` with new commit hashes
  - Prevents supply chain attacks by requiring manual review

### Claude Code Configuration (claude-global/)
- `statusline-command.sh`: Custom statusline script for Claude Code
  - Displays: timestamp with timezone, current directory, git branch
  - Shows: model name, session duration, message count
  - Auto-symlinked by `setup.sh` to `~/.claude/statusline-command.sh`
  - Takes effect only once a `statusLine` entry points at it in `~/.claude/settings.json` (see README.md) — that file is machine-local, so this repo can't wire it up for you
- `statusline-test.sh`: One-line stub that prints a fixed string. Point `statusLine` at it to confirm the harness is invoking the configured command at all, then switch back
- `notify.sh`: Reads a JSON payload on stdin (`title`, `message`) and raises a macOS notification via `osascript`. Written for a Claude Code notification hook. Symlinked by `setup.sh` to `~/.claude/notify.sh`
- `cc-tab-status.sh`: Claude Code hook that sets the iTerm2 tab colour and status-bar dot from session state, replacing iTerm2's bundled cc-status shim. Symlinked by `setup.sh` to `~/.claude/cc-tab-status.sh`

## Development Workflow

### Adding New Packages
```bash
# Install with brew
brew install <package>

# Update Brewfile and commit
./scripts/brewdump
```

### Modifying Configuration
```bash
# Edit aliases
vim ~/.dotfiles/aliases.sh
source ~/.zshrc  # or use 'reload' alias

# Edit vim config
vim ~/.dotfiles/.vimrc
# Reopen vim or :source ~/.vimrc

# Edit git config
vim ~/.dotfiles/.config/git/config
# Changes take effect immediately

# Edit Starship prompt
vim ~/.dotfiles/.config/starship.toml
# Changes take effect on next prompt
```

### Syncing to New Machine
```bash
git clone https://github.com/srhaber/dotfiles ~/.dotfiles
cd ~/.dotfiles
./setup.sh
```

## Important Notes

- **nvm**: Not installed automatically. Use official installer from https://github.com/nvm-sh/nvm (not Homebrew)
- **Nerd Fonts**: Required for Starship icons. Install via Brewfile: `font-meslo-lg-nerd-font`
- **macOS defaults**: `.macos` script available for system preferences (requires logout/restart)
- **Secrets**: Store sensitive config in `~/.secrets.sh` (sourced by .zshrc, not tracked in git)
- **iTerm2 theme**: Manual import required from `iterm2/Tomorrow-Night.itermcolors`

## Claude Code Configuration Structure

This repo manages two tiers of Claude Code configuration. A third tier — `settings.json`, hooks, and plugins — is machine-local and deliberately outside the repo (see below).

### Global Configuration (`claude-global/`)
Symlinked to `~/.claude/` and applies to **all projects** on your machine:
- `claude-global/CLAUDE.md` - Personal preferences for every project: communication, documents and visuals, when to ask versus act, git, code, and delegation
- `claude-global/commands/` - Global slash commands. Currently empty (kept so the `~/.claude/commands` link resolves); `/handoff` and `/save-session` became `/sh:handoff` and `/sh:save` in the `sh` plugin
- `claude-global/prompts/` - Tool-agnostic copies of the handoff and save prompts, for pasting into other agents. **Not linked into `~/.claude`**, so Claude Code never loads them as commands
- `claude-global/agents/` - Custom agent definitions. Currently empty; `setup.sh` symlinks the directory itself, so a new agent file is live as soon as it's added — no re-run needed
- `claude-global/statusline-command.sh` - Custom statusline with git, time, session info

**Skills and plugins are not managed by this repo.** Every other slash command comes from Claude Code itself (`/ship`, `/code-review`, `/security-review` are built in) or from an installed plugin (`/sh:*`, from `dev-toolkit`). Plugins live in `~/.claude/plugins/`, are enabled through `~/.claude/settings.json`, and are recorded per-machine in `~/.claude/plugins/installed_plugins.json`. `scripts/export-claude-plugins` snapshots the enabled-plugin list into `claude-global/plugins.json` as a local, gitignored file for reference (it names this machine's private marketplaces, so it is never committed).

**`~/.claude/skills/` is machine-local, like plugins.** It may be a symlink into a separate repo, and this repo never creates it. Other skills arrive with plugins, or are dropped into a project's own `.claude/skills/`.

### Project-Specific Configuration (`CLAUDE.md`)
Applies **only** when working in the dotfiles repository:
- `CLAUDE.md` - Instructions specific to this dotfiles repo (architecture, workflows, setup)

This separation allows you to have personal preferences that apply everywhere, while still maintaining project-specific documentation and commands for individual repositories.

## File Organization

```
.
├── setup.sh              # Main installation script
├── Brewfile              # Homebrew packages/casks
├── zsh-plugin-versions.txt # Pinned versions for custom zsh plugins
├── .zshrc                # Zsh configuration
├── .vimrc                # Vim configuration
├── .tmux.conf            # Tmux configuration
├── .gemrc                # Ruby gems configuration
├── .terraformrc          # Terraform configuration
├── .macos                # macOS system preferences script
├── aliases.sh            # Custom shell aliases
├── scripts/              # Dotfiles repo maintenance scripts (off PATH)
│   ├── brewdump          # Brewfile update/commit script
│   ├── export-claude-plugins # Snapshot enabled plugins to claude-global/plugins.json
│   └── update-zsh-plugins # Update custom oh-my-zsh plugins
├── bin/                  # System-wide utility scripts (on PATH)
├── lib/                  # Support code and shared libraries (off PATH)
├── .config/
│   ├── git/              # Git config, helpers, ignore
│   └── starship.toml     # Starship prompt config
├── claude-global/        # Global Claude Code config (symlinked to ~/.claude/)
│   ├── CLAUDE.md         # Personal preferences for all projects
│   ├── commands/         # Global slash commands (empty; the link must resolve)
│   ├── prompts/          # Tool-agnostic handoff.md, save.md; not linked
│   ├── agents/           # Custom agent definitions (empty; dir is symlinked)
│   ├── notify.sh         # macOS notification helper for a notification hook
│   ├── cc-tab-status.sh  # iTerm2 tab colour and status dot from Claude Code hooks
│   ├── statusline-command.sh
│   └── statusline-test.sh
├── CLAUDE.md             # Project-specific Claude instructions (this repo only)
├── .vim/                 # Vim plugins and runtime
└── iterm2/               # iTerm2 color schemes
```
