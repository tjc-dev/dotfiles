# Login shell profile

# Homebrew (Apple Silicon / Intel)
if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv zsh)"
elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv zsh)"
fi

# OrbStack command-line tools and shell integration
if [[ -f "$HOME/.orbstack/shell/init.zsh" ]]; then
    source "$HOME/.orbstack/shell/init.zsh" 2>/dev/null || :
fi

# User-local binaries (uv, CLI installers, etc.)
export PATH="$HOME/.local/bin:$PATH"
