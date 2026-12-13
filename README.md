# Shaun's Dotfiles

Modern development environment configuration for macOS (2025).

## Quick Setup

### Automated Setup (Recommended)

```bash
git clone https://github.com/srhaber/dotfiles ~/.dotfiles
cd ~/.dotfiles
./setup.sh
```

**Non-interactive mode** (auto-accept all prompts):
```bash
./setup.sh -y
```

The setup script will:
- Install Homebrew (if not present)
- Install all packages from Brewfile
- Create symlinks for all dotfiles
- Install Vim plugins
- Install oh-my-zsh (if not present)
- Optionally apply macOS system preferences

**Safe & Idempotent:** The script checks before overwriting files and can be run multiple times safely.

**Command-line options:**
- `-y, --yes` - Auto-accept all prompts (non-interactive mode)
- `-h, --help` - Show usage information

---

## Manual Setup

If you prefer to set up manually:

### 1. Install Homebrew
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

### 2. Clone this repository
```bash
git clone https://github.com/srhaber/dotfiles ~/.dotfiles
cd ~/.dotfiles
```

### 3. Install applications and tools
```bash
brew bundle install --file=~/.dotfiles/Brewfile
```

### 4. Create symlinks
```bash
ln -s ~/.dotfiles/.zshrc ~/.zshrc
ln -s ~/.dotfiles/.vimrc ~/.vimrc
ln -s ~/.dotfiles/.tmux.conf ~/.tmux.conf
ln -s ~/.dotfiles/.gemrc ~/.gemrc
ln -s ~/.dotfiles/.terraformrc ~/.terraformrc

# Create XDG-compliant config symlinks
mkdir -p ~/.config
ln -s ~/.dotfiles/.config/git ~/.config/git
ln -s ~/.dotfiles/.config/starship.toml ~/.config/starship.toml

# Create Claude Code global config symlinks
mkdir -p ~/.claude
ln -s ~/.dotfiles/claude-global/statusline-command.sh ~/.claude/statusline-command.sh
ln -s ~/.dotfiles/claude-global/CLAUDE.md ~/.claude/CLAUDE.md
ln -s ~/.dotfiles/claude-global/commands ~/.claude/commands
ln -s ~/.dotfiles/claude-global/agents ~/.claude/agents
chmod +x ~/.claude/statusline-command.sh
```

### 5. Configure iTerm2

**Install color theme:**
1. Open iTerm2 and press `Cmd + ,` to open Preferences
2. Go to **Profiles** → **Colors**
3. Click **Color Presets** → **Import...**
4. Navigate to `~/.dotfiles/iterm2/Tomorrow-Night.itermcolors`
5. Select **Tomorrow Night** from the Color Presets dropdown

*Browse 425+ alternative color schemes at: https://github.com/mbadolato/iTerm2-Color-Schemes*

**Set Nerd Font:**
1. In Preferences, go to **Profiles** → **Text**
2. Click **Change Font**
3. Select **MesloLGM Nerd Font** or **MesloLGS Nerd Font**
4. Recommended size: 13 or 14

### 6. Reload shell
```bash
source ~/.zshrc
```

## Key Components

### Configuration Structure
This dotfiles repo follows the XDG Base Directory specification where supported:
- `~/.config/git/` - Git configuration (config, ignore patterns, helper scripts)
- `~/.config/starship.toml` - Starship prompt configuration
- Traditional dotfiles remain at `~/` for tools without XDG support (.zshrc, .vimrc, etc.)

### Docker Desktop (`docker/`)
`docker/daemon.json` is **copied** to `~/.docker/daemon.json` by `setup.sh`, not
symlinked. Docker Desktop rewrites that file on startup and replaces it rather
than writing through it, so a symlink there survives exactly one boot and then
quietly becomes a regular file. Refresh the repo copy after changing anything
under Settings > Docker Engine:

```bash
./scripts/export-docker-daemon
```

The file carries one thing: a ceiling on the BuildKit cache.

The trap it exists to avoid is that `defaultKeepStorage` — and its modern name
`defaultReservedSpace` — is a *floor*, the amount GC will never reclaim below,
not a cap. With no `defaultMaxUsedSpace` the cache grows without limit even
though a "limit" appears to be set. Check what the daemon actually applied with:

```bash
docker buildx inspect desktop-linux
```

Each rule prints its real `Reserved Space` / `Max Used Space` / `Min Free Space`.
A key that did not take shows up as a missing line rather than an error — and an
*invalid* key makes dockerd refuse to start, which surfaces only as Docker
Desktop stuck in "starting" with nothing in any log. The authoritative schema is
`BuilderGCRule` in `moby/moby` — `daemon/config/builder.go`.

`~/.docker/config.json` is **not** tracked; it holds credential-helper and
registry auth state.

### Installed Packages

**See [PACKAGES.md](PACKAGES.md)** for comprehensive package documentation including:
- All brews, casks, and VS Code extensions
- Descriptions, usage examples, and official links
- Package management commands
- Why each tool was included

### Vim Setup
This configuration uses **vim-plug** for modern plugin management.

**Included plugins:**
- `vim-sensible` - Sensible defaults
- `vim-fugitive` - Git integration
- `vim-commentary` - Easy commenting (use `gcc` to toggle comments)
- `vim-surround` - Surround text objects
- `vim-gitgutter` - Git diff indicators in gutter
- `fzf.vim` - Fuzzy file finder
- `ale` - Asynchronous linting and fixing
- `nerdtree` - File explorer
- `vim-airline` - Enhanced status line

**Key bindings:**
- `Ctrl-t` - Toggle NERDTree file explorer
- `Ctrl-p` - Fuzzy find files
- `Ctrl-b` - Switch between buffers
- `Ctrl-f` - Search in files (ripgrep)
- `gcc` - Toggle comment on current line
- `F6` - Toggle paste mode

**First-time setup:**
After symlinking `.vimrc`, open vim and run:
```bash
vim +PlugInstall +qall
```

This will install all plugins automatically.

## Shell Enhancements

This configuration includes modern zsh plugins and tools for an enhanced shell experience.

### Custom oh-my-zsh Plugins

Three custom plugins are automatically installed by `setup.sh`:

**fzf-tab** - Replaces zsh's default completion with fuzzy finder
- Press `Tab` to trigger fuzzy search on completions
- Works with all commands (cd, git, kubectl, etc.)
- Preview windows for files and directories
- Use arrow keys to navigate, `Enter` to select

**zsh-autosuggestions** - Command suggestions from history
- Ghost text appears as you type based on command history
- Accept with `Ctrl+Space`, `→` (right arrow), or `End`
- Suggestions based on command history
- Example: Type `cd d` → see "dotfiles" in gray → press `Ctrl+Space` to accept

**zsh-syntax-highlighting** - Real-time syntax validation
- Valid commands appear in green as you type
- Invalid commands appear in red
- Catches typos before you hit enter

### Plugin Version Management

Custom plugins are **pinned to specific commits** for security and reproducibility. Versions are tracked in `zsh-plugin-versions.txt`.

**Updating plugins:**
```bash
~/.dotfiles/scripts/update-zsh-plugins
```

This script will:
1. Fetch latest commits from each plugin's repository
2. Show you the changelog and diff for each update
3. Prompt you to accept or skip each update
4. Update `zsh-plugin-versions.txt` with new commits
5. Remind you to commit the version file

This approach prevents supply chain attacks and ensures you review changes before they affect your shell.

### zoxide - Smart Directory Navigation

Zoxide replaces `cd` with intelligent directory jumping based on frequency and recency.

**Usage:**
```bash
z dotfiles          # Jump to ~/.dotfiles
z doc               # Jump to most frequent/recent directory matching "doc"
zi dotfiles         # Interactive selection with fzf
```

**Learning:** zoxide learns from your `cd` usage over time. The more you navigate, the smarter it gets.

### Additional Features

- **Starship prompt** - Shows git status, command duration, exit codes
- **fzf** - Fuzzy finder integrated with Ctrl-R (history), Ctrl-T (files)
- **Modern CLI tools** - bat, ripgrep, fd, eza (see [PACKAGES.md](PACKAGES.md))

## Package Management

See **[PACKAGES.md](PACKAGES.md)** for complete package management guide including Homebrew commands and version manager usage.

**Quick commands:**
```bash
brew bundle install                      # Install from Brewfile
~/.dotfiles/scripts/brewdump             # Update Brewfile and push to git
~/.dotfiles/scripts/export-claude-plugins # Export Claude plugins and push to git
```

## macOS System Preferences

Run the `.macos` script to set sensible macOS defaults:

```bash
~/.dotfiles/.macos
```

This configures:
- Finder settings (show hidden files, extensions, path bar)
- Dock settings (auto-hide, animations)
- Screenshot settings (PNG format, no shadow)
- Keyboard and trackpad improvements
- And more...

**Note:** Some changes require logout/restart to take effect.


## Claude Code Setup

This repo includes both **global** and **project-specific** Claude Code configuration:

### Global Configuration (`claude-global/`)
Applies to all projects on your machine (symlinked to `~/.claude/`):
- **`claude-global/CLAUDE.md`** - Personal preferences and instructions for Claude across all projects
- **`claude-global/commands/`** - Global slash commands (currently none; `/handoff` and `/save-session` moved to the `sh` plugin in dev-toolkit as `/sh:handoff` and `/sh:save`)
- **`claude-global/prompts/`** - Tool-agnostic handoff and save prompts for other agents; not symlinked anywhere
- **`claude-global/agents/`** - Custom agent definitions (currently empty; the directory itself is symlinked, so new agents need no re-run)
- **`claude-global/statusline-command.sh`** - Custom statusline script
- **`claude-global/statusline-test.sh`** - Stub that prints a fixed string, to confirm the harness is calling your configured `statusLine` command
- **`claude-global/notify.sh`** - macOS notification helper for a notification hook (tracked, but not symlinked by `setup.sh`)

`~/.claude/settings.json`, `~/.claude/hooks/`, and `~/.claude/plugins/` are **not** managed by this repo — they're machine-local, and may be plain files on one machine and symlinks into a separate repo on another. `claude-global/plugins.json` is a generated snapshot rather than a tracked source of truth; it is gitignored and exists only after you run `./scripts/export-claude-plugins`. It stays untracked because an enabled-plugin list names the private marketplaces a machine is wired to, which is machine-local, not a personal preference.

### Project-Specific Configuration (`.claude/`, `CLAUDE.md`)
Applies only when working in the dotfiles repo:
- **`.claude/settings.local.json`** - Machine-local permissions for this repo (untracked)
- **`CLAUDE.md`** - Instructions specific to managing this dotfiles repository

### Statusline

The custom statusline displays:
- **Timestamp with timezone** - Shows day, date, time, and timezone (e.g., `[Tue 2025-10-14 14:30:45 PDT]`)
- **Current directory** - Full path to working directory
- **Git branch** - Current branch if in a git repository
- **Model name** - Which Claude model is being used
- **Session duration** - How long the current session has been active
- **Message count** - Number of messages in the current conversation

### Setup Instructions

After running `./setup.sh`, the global configuration from `claude-global/` will be symlinked to `~/.claude/`:
- `statusline-command.sh` - Custom statusline script
- `CLAUDE.md` - Personal Claude preferences and instructions
- `commands/` - Global slash commands (currently none)
- `agents/` - Custom agent definitions

These configs apply to all Claude Code sessions on your machine. Every other command — `/ship`, `/code-review`, `/security-review`, the `superpowers:*` skills — comes from an installed plugin, not from this repo.

### Manual Settings Configuration

After `setup.sh` symlinks the global config, you need to manually configure `~/.claude/settings.json`:

**1. Statusline:**
```json
{
  "statusLine": {
    "type": "command",
    "command": "/Users/YOUR_USERNAME/.claude/statusline-command.sh"
  }
}
```

Replace `YOUR_USERNAME` with your actual username, then restart Claude Code.

**2. Plugins:**

Copy the `enabledPlugins` section from `claude-global/plugins.json` into your `~/.claude/settings.json`. That file is generated, so create it first by running `./scripts/export-claude-plugins` on a machine where your plugins are already enabled. The list below is an example — yours will differ per machine:

```json
{
  "statusLine": { ... },
  "enabledPlugins": {
    "pr-review-toolkit@claude-code-plugins": true,
    "code-review@claude-code-plugins": true,
    "commit-commands@claude-code-plugins": true
  }
}
```

**Managing plugins:**
- Add/remove plugins via the `/plugin` UI in Claude Code
- Run `./scripts/export-claude-plugins` to write or refresh `plugins.json` from `~/.claude/settings.json`
- On new machines, manually copy from `plugins.json` to `settings.json`

### Example Output

```
[Tue 2025-10-14 14:30:45 PDT] /Users/shaber/dotfiles on master
Claude Opus 5 (15m23s) (52 msgs)
```

The statusline updates automatically as you work, showing real-time session information.
