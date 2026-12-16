# CLAUDE.md

Personal dotfiles for a macOS (Apple Silicon only) dev environment: zsh, Vim, iTerm2, git, Claude Code. XDG paths where the tool supports them. `README.md` and `PACKAGES.md` hold the user-facing docs; read the files themselves for aliases, key bindings and plugin lists.

## Setup

- `./setup.sh` (`-y` for non-interactive) is idempotent: installs Homebrew packages, symlinks dotfiles (backing up what it replaces), installs vim-plug plugins and oh-my-zsh, optionally applies `.macos`.
- The repo is at `~/dotfiles`; `~/.dotfiles` is a symlink to it.
- `./scripts/brewdump` rewrites `Brewfile` from installed packages, **then commits and pushes to `master` itself**. Run it only when that push is wanted.
- Not installed by setup: nvm (use the official installer, not Homebrew). Manual: import `iterm2/Tomorrow-Night.itermcolors`; Starship icons need a Nerd Font (`font-meslo-lg-nerd-font`, in the Brewfile).
- Secrets go in `~/.secrets.sh` (sourced by `.zshrc`, never tracked).

## Symlinks

- `~/.zshrc`, `~/.vimrc`, `~/.tmux.conf`, `~/.gemrc`, `~/.terraformrc`; `~/.config/git/` and `~/.config/starship.toml`.
- `claude-global/*` → `~/.claude/*`.
- **Not managed here:** `~/.claude/settings.json`, `hooks/`, `skills/` and `plugins/`. They are machine-local (a plain file on one machine, a symlink into another repo on another), and `setup.sh` never creates or overwrites them.

## zsh plugins are pinned on purpose

Custom oh-my-zsh plugins (fzf-tab, zsh-autosuggestions, zsh-syntax-highlighting, which must stay last) are pinned to commits in `zsh-plugin-versions.txt`. Never bump a pin by hand or unprompted: `scripts/update-zsh-plugins` shows each upstream diff and asks for approval, which is the supply-chain control.

## `claude-global/`

- `CLAUDE.md`: the global instructions, live for every project. Edits here are shared-state writes. Keep it free of anything specific to one workplace or harness.
- `commands/` and `agents/` are empty on purpose. `commands/` must exist so the link resolves (the old `/handoff` and `/save-session` are now `/sh:handoff` and `/sh:save` in the `sh` plugin); `agents/` is symlinked as a directory, so a new file is live at once.
- `prompts/`: tool-agnostic copies of the handoff and save prompts for pasting into other agents. Not linked into `~/.claude`.
- `statusline-command.sh` takes effect only once a `statusLine` entry in `~/.claude/settings.json` points at it; this repo can't wire that up. `statusline-test.sh` is a fixed-string stub for checking the harness runs the command at all.
- `notify.sh` (macOS notification from a hook's JSON payload) and `cc-tab-status.sh` (iTerm2 tab colour and status dot from session state) are symlinked by `setup.sh`.
- `scripts/export-claude-plugins` writes the enabled-plugin list to `claude-global/plugins.json`: gitignored, because it names this machine's private marketplaces. Never commit it.
- Skills and plugins are not managed here. Slash commands come from Claude Code itself or from installed plugins (`/sh:*`, from `dev-toolkit`).

## Layout notes

- `scripts/`: maintenance scripts for this repo, off PATH. `bin/`: utilities on PATH. `lib/`: support code, off PATH.
- `.vim/plugged/` is gitignored; vim-plug installs it.
