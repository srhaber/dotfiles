#!/bin/bash

# Dotfiles Setup Script
# Safe, idempotent installation of dotfiles and configuration
# Usage: ./setup.sh [OPTIONS]

# Show usage information
usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS]

Safe, idempotent installation of dotfiles and configuration.

OPTIONS:
    -y, --yes       Auto-accept all prompts (non-interactive mode)
    -h, --help      Show this help message and exit

EXAMPLES:
    $(basename "$0")           # Interactive mode (default)
    $(basename "$0") -y        # Auto-accept all prompts
    $(basename "$0") --help    # Show this help

EOF
    exit 0
}

# Parse command line arguments
AUTO_YES=false
while [[ $# -gt 0 ]]; do
    case $1 in
        -y|--yes)
            AUTO_YES=true
            shift
            ;;
        -h|--help)
            usage
            ;;
        *)
            echo "Unknown option: $1"
            echo "Run '$(basename "$0") --help' for usage information."
            exit 1
            ;;
    esac
done

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Track errors
ERROR_COUNT=0

# Helper functions
info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    ((ERROR_COUNT++))
}

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Prompt helper - returns 0 for yes, 1 for no
prompt_or_auto() {
    local prompt="$1"
    if [ "$AUTO_YES" = true ]; then
        return 0
    fi
    read -p "$prompt (y/n) " -n 1 -r
    echo
    [[ $REPLY =~ ^[Yy]$ ]]
}

# Backup existing file with timestamp
backup_file() {
    local file="$1"
    local backup="${file}.backup-$(date +%Y%m%d-%H%M%S)"
    mv "$file" "$backup"
    info "Backed up: $backup"
}

# Create symlink with proper handling
safe_symlink() {
    local source="$1"
    local target="$2"

    # Already correctly linked
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
        return 0
    fi

    # Existing symlink pointing elsewhere
    if [ -L "$target" ]; then
        warning "Symlink exists but points to: $(readlink "$target")"
        if prompt_or_auto "Replace with $source?"; then
            rm "$target"
        else
            return 0
        fi
    fi

    # Regular file exists
    if [ -e "$target" ]; then
        warning "File exists: $target"
        if prompt_or_auto "Backup and replace with symlink?"; then
            backup_file "$target"
        else
            return 0
        fi
    fi

    ln -s "$source" "$target"
    success "Linked: $target"
}

# Generic component installer
install_component() {
    local name="$1"
    local check_cmd="$2"
    local install_cmd="$3"
    local prompt_msg="$4"

    if eval "$check_cmd"; then
        success "$name found"
        return 0
    fi

    warning "$name not found"
    if prompt_or_auto "$prompt_msg"; then
        if eval "$install_cmd"; then
            success "$name installed"
            return 0
        else
            error "Failed to install $name"
            return 1
        fi
    else
        warning "$name not installed"
        return 1
    fi
}

# Main setup
main() {
    info "Starting dotfiles setup..."
    echo

    # Get script directory
    DOTFILES_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
    info "Dotfiles directory: $DOTFILES_DIR"
    echo

    # Install Homebrew
    install_component \
        "Homebrew" \
        "command_exists brew" \
        "/bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\" && \
         eval \"\$(/opt/homebrew/bin/brew shellenv)\"" \
        "Install Homebrew?"
    echo

    # Install packages from Brewfile
    if [ -f "$DOTFILES_DIR/Brewfile" ]; then
        if prompt_or_auto "Install/update Homebrew packages?"; then
            info "Installing packages from Brewfile..."
            if brew bundle install --file="$DOTFILES_DIR/Brewfile"; then
                success "Homebrew packages installed"
            else
                error "Some Homebrew packages failed to install"
            fi
        else
            warning "Skipped Homebrew package installation"
        fi
    else
        warning "Brewfile not found, skipping package installation"
    fi
    echo

    # Create symlinks
    info "Creating symlinks for dotfiles..."

    # Traditional dotfiles
    declare -a DOTFILES=(
        ".zshrc"
        ".vim"
        ".vimrc"
        ".tmux.conf"
        ".gemrc"
        ".terraformrc"
    )

    for file in "${DOTFILES[@]}"; do
        safe_symlink "$DOTFILES_DIR/$file" "$HOME/$file"
    done

    # XDG-compliant configs
    mkdir -p "$HOME/.config"
    safe_symlink "$DOTFILES_DIR/.config/starship.toml" "$HOME/.config/starship.toml"
    safe_symlink "$DOTFILES_DIR/.config/git" "$HOME/.config/git"

    # Dotfiles directory symlink (allows both ~/dotfiles and ~/.dotfiles to work)
    safe_symlink "$DOTFILES_DIR" "$HOME/.dotfiles"

    # Create personal bin directory for user scripts (takes precedence over dotfiles/bin)
    if [ ! -d "$HOME/bin" ]; then
        mkdir -p "$HOME/bin"
        success "Created $HOME/bin directory"
    else
        success "$HOME/bin directory exists"
    fi

    # Claude Code global configuration (applies to all projects)
    mkdir -p "$HOME/.claude"
    safe_symlink "$DOTFILES_DIR/claude-global/statusline-command.sh" "$HOME/.claude/statusline-command.sh"
    safe_symlink "$DOTFILES_DIR/claude-global/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
    safe_symlink "$DOTFILES_DIR/claude-global/commands" "$HOME/.claude/commands"
    safe_symlink "$DOTFILES_DIR/claude-global/agents" "$HOME/.claude/agents"
    # notify.sh was tracked here but never linked, so ~/.claude held a copy kept
    # in sync by hand — which is how it ended up forked into a work repo.
    safe_symlink "$DOTFILES_DIR/claude-global/notify.sh" "$HOME/.claude/notify.sh"
    safe_symlink "$DOTFILES_DIR/claude-global/cc-tab-status.sh" "$HOME/.claude/cc-tab-status.sh"
    # Skills are not managed here — they arrive with installed plugins, or live in
    # a project's own .claude/skills/. settings.json, hooks/ and skills/ are not
    # machine-local either: on some machines they symlink into a separate
    # work-managed repo, which is deliberately out of scope for personal
    # dotfiles. This script never touches them.
    chmod +x "$HOME/.claude/statusline-command.sh" 2>/dev/null
    echo

    # VS Code user settings (personal + machine-agnostic; per-project settings
    # live in each repo's .vscode/). VS Code rewrites settings.json when you
    # change a setting through the UI — if it ever replaces the file instead of
    # writing through it, this symlink turns into a regular file and the repo
    # copy silently stops updating. Worth an `ls -la` after a UI change.
    VSCODE_USER_DIR="$HOME/Library/Application Support/Code/User"
    if [ -d "$(dirname "$VSCODE_USER_DIR")" ]; then
        mkdir -p "$VSCODE_USER_DIR"
        safe_symlink "$DOTFILES_DIR/vscode/settings.json" "$VSCODE_USER_DIR/settings.json"
        info "Restore extensions with: xargs -n1 code --install-extension < $DOTFILES_DIR/vscode/extensions.txt"
    fi
    echo

    # Docker Desktop daemon config. Only builder.gc lives here: defaultKeepStorage
    # (and its modern name defaultReservedSpace) is a FLOOR, the amount BuildKit
    # will never reclaim below — not a cap. Without defaultMaxUsedSpace the build
    # cache grows unbounded, which looks exactly like a configured limit being
    # ignored. Verify a change with
    # `docker buildx inspect desktop-linux`, which prints each rule's real
    # thresholds: a key that did not take shows up as a missing line, not an error.
    # A bad key is worse than ignored — dockerd refuses to start and Docker Desktop
    # hangs in "starting" with nothing in any log. Valid rule keys are only all,
    # filter, reservedSpace, maxUsedSpace, minFreeSpace (see moby/moby
    # daemon/config/builder.go); there is no keepDuration.
    #
    # COPIED, not symlinked. Docker Desktop rewrites ~/.docker/daemon.json on
    # startup and replaces the file rather than writing through it, so a symlink
    # here survives exactly one boot and then silently becomes a regular file —
    # measured, not assumed. Pull changes back into the repo with
    # ./scripts/export-docker-daemon after editing Settings > Docker Engine.
    #
    # ~/.docker/config.json is deliberately NOT tracked — it holds credential
    # helper and registry auth state.
    if [ -d "$HOME/.docker" ] || command -v docker >/dev/null 2>&1; then
        mkdir -p "$HOME/.docker"
        if [ ! -f "$HOME/.docker/daemon.json" ]; then
            cp "$DOTFILES_DIR/docker/daemon.json" "$HOME/.docker/daemon.json"
            success "Installed ~/.docker/daemon.json (restart Docker Desktop to apply)"
        elif diff -q "$DOTFILES_DIR/docker/daemon.json" "$HOME/.docker/daemon.json" >/dev/null 2>&1; then
            success "~/.docker/daemon.json matches the repo copy"
        else
            warning "~/.docker/daemon.json differs from the repo copy; left it alone"
            info "  compare: diff $DOTFILES_DIR/docker/daemon.json ~/.docker/daemon.json"
            info "  adopt:   ./scripts/export-docker-daemon"
        fi
    fi
    echo

    # Install Vim plugins
    if [ -f "$HOME/.vimrc" ] && prompt_or_auto "Install Vim plugins with vim-plug?"; then
        info "Installing Vim plugins..."
        if vim +PlugInstall +qall 2>/dev/null; then
            success "Vim plugins installed"
        else
            error "Failed to install Vim plugins"
        fi
    fi
    echo

    # Install oh-my-zsh
    install_component \
        "oh-my-zsh" \
        "[ -d \"\$HOME/.oh-my-zsh\" ]" \
        "sh -c \"\$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)\" \"\" --unattended" \
        "Install oh-my-zsh?"
    echo

    # Install custom oh-my-zsh plugins (pinned to specific versions)
    if [ -d "$HOME/.oh-my-zsh" ]; then
        info "Installing custom oh-my-zsh plugins (pinned versions)..."
        ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
        VERSIONS_FILE="$DOTFILES_DIR/zsh-plugin-versions.txt"

        # Plugin configuration: name|repo_url
        declare -a PLUGINS=(
            "fzf-tab|https://github.com/Aloxaf/fzf-tab"
            "zsh-autosuggestions|https://github.com/zsh-users/zsh-autosuggestions"
            "zsh-syntax-highlighting|https://github.com/zsh-users/zsh-syntax-highlighting.git"
        )

        # Read pinned versions from file
        declare -A PINNED_VERSIONS
        if [ -f "$VERSIONS_FILE" ]; then
            while IFS='=' read -r plugin_name git_ref; do
                # Skip comments and empty lines
                [[ "$plugin_name" =~ ^#.*$ ]] || [ -z "$plugin_name" ] && continue
                PINNED_VERSIONS[$plugin_name]=$git_ref
            done < "$VERSIONS_FILE"
        else
            warning "Version file not found: $VERSIONS_FILE"
            warning "Plugins will be installed but not pinned to specific versions"
        fi

        # Install each plugin
        for plugin_config in "${PLUGINS[@]}"; do
            plugin_name="${plugin_config%%|*}"
            plugin_url="${plugin_config##*|}"
            plugin_dir="$ZSH_CUSTOM/plugins/$plugin_name"
            pinned_version="${PINNED_VERSIONS[$plugin_name]}"

            if [ ! -d "$plugin_dir" ]; then
                info "Installing $plugin_name..."
                if git clone "$plugin_url" "$plugin_dir" 2>/dev/null; then
                    if [ -n "$pinned_version" ]; then
                        if git -C "$plugin_dir" checkout "$pinned_version" 2>/dev/null; then
                            success "Installed $plugin_name (pinned to ${pinned_version:0:7})"
                        else
                            error "Failed to checkout $pinned_version for $plugin_name"
                        fi
                    else
                        success "Installed $plugin_name (no version pin)"
                    fi
                else
                    error "Failed to clone $plugin_name"
                fi
            else
                # Already installed - verify it's on correct version
                if [ -n "$pinned_version" ]; then
                    current_commit=$(git -C "$plugin_dir" rev-parse HEAD 2>/dev/null)
                    if [ "$current_commit" = "$pinned_version" ]; then
                        success "$plugin_name already installed (pinned to ${pinned_version:0:7})"
                    else
                        warning "$plugin_name installed but not on pinned version (${pinned_version:0:7})"
                        info "Run ~/.dotfiles/scripts/update-zsh-plugins to sync versions"
                    fi
                else
                    success "$plugin_name already installed"
                fi
            fi
        done
    else
        warning "oh-my-zsh not found, skipping custom plugin installation"
    fi
    echo

    # Configure pyenv Python version
    if command_exists pyenv && pyenv versions --bare | grep -q "3.11.14"; then
        info "Setting pyenv global to 3.11.14..."
        pyenv global 3.11.14
        pyenv rehash
        success "Python 3.11.14 set as global"
    else
        warning "pyenv or Python 3.11.14 not found"
        info "Install with: pyenv install 3.11.14 && pyenv global 3.11.14"
    fi
    echo

    # Verify Starship
    if command_exists starship; then
        success "Starship found: $(starship --version)"
    else
        warning "Starship not found (should be installed via Brewfile)"
    fi
    echo

    # Verify direnv
    if command_exists direnv; then
        success "direnv found: $(direnv --version)"
    else
        warning "direnv not found (should be installed via Brewfile)"
    fi
    echo

    # Install Claude Code
    install_component \
        "Claude Code" \
        "command_exists claude" \
        "npm install -g @anthropic-ai/claude-code 2>/dev/null" \
        "Install Claude Code via npm? (requires Node.js)"
    echo

    # Install OpenAI Codex
    install_component \
        "OpenAI Codex" \
        "command_exists codex" \
        "npm install -g @openai/codex 2>/dev/null" \
        "Install OpenAI Codex via npm? (requires Node.js)"
    echo

    # Apply macOS defaults
    if [ -f "$DOTFILES_DIR/.macos" ]; then
        if prompt_or_auto "Apply macOS defaults? (requires restart/logout for some changes)"; then
            info "Applying macOS defaults..."
            if bash "$DOTFILES_DIR/.macos"; then
                success "macOS defaults applied"
            else
                error "Failed to apply some macOS defaults"
            fi
        else
            warning "Skipped macOS defaults"
        fi
    fi
    echo

    # Final summary
    if [ $ERROR_COUNT -eq 0 ]; then
        success "=========================================="
        success "Dotfiles setup complete!"
        success "=========================================="
    else
        warning "=========================================="
        warning "Setup complete with $ERROR_COUNT error(s)"
        warning "=========================================="
    fi
    echo

    info "Next steps:"
    echo "  1. Restart your terminal or run: source ~/.zshrc"
    echo "  2. Import iTerm2 color theme from $DOTFILES_DIR/iterm2/"
    echo "  3. Set iTerm2 font to 'MesloLGM Nerd Font'"
    echo "  4. Configure GUI apps (Raycast, etc.)"
    echo
    info "For more information, see: $DOTFILES_DIR/README.md"

    [ $ERROR_COUNT -gt 0 ] && exit 1
    exit 0
}

# Run main function
main
