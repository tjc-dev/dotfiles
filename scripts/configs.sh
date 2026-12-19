#!/usr/bin/env bash
# ==============================================
# Module: Tool configurations (XDG ~/.config & tmux)
# ==============================================
# Symlinks individual sanitized config files from config/ into their
# target paths without touching sibling auth or state files (such as
# ~/.config/gh/hosts.yml or Atuin's local database/session):
#   - ~/.config/starship.toml      (Starship prompt)
#   - ~/.config/atuin/config.toml  (Atuin shell history)
#   - ~/.config/gh/config.yml      (GitHub CLI)
#   - ~/.config/zed/settings.json  (Zed editor)
#   - ~/.tmux.conf                 (tmux)

REPO_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
CONFIGS_SRC="$REPO_DIR/config"

# Fallback logging helpers if this script is run directly outside setup.sh
if ! declare -F log &>/dev/null; then
    log()        { echo "$1"; }
    log_change() { echo "  [CHANGED] $1"; }
    log_skip()   { :; }
fi

format_config_home_path() {
    local path="$1"
    if [[ "$path" == "$HOME"/* ]]; then
        printf '~/%s' "${path#"$HOME"/}"
    else
        printf '%s' "$path"
    fi
}

# Back up a colliding real file or directory into ~/.dotfiles-backups/
backup_config_collision() {
    local dest="$1"
    local target_dir="$2"
    local file_name="$3"

    local target_rel="${target_dir#"$HOME"/}"
    if [[ "$target_dir" == "$HOME" ]]; then
        target_rel=""
    elif [[ "$target_rel" == "$target_dir" ]]; then
        target_rel="$(basename "$target_dir")"
    fi

    local backup_root="$HOME/.dotfiles-backups"
    if [[ -n "$target_rel" ]]; then
        backup_root="$backup_root/$target_rel"
    fi
    mkdir -p "$backup_root"

    local timestamp
    timestamp="$(date +%Y%m%d_%H%M%S)"
    local backup="$backup_root/${file_name}.backup.${timestamp}"

    # Avoid overwriting a backup created within the same second
    local suffix=1
    while [[ -e "$backup" || -L "$backup" ]]; do
        backup="$backup_root/${file_name}.backup.${timestamp}.${suffix}"
        suffix=$((suffix + 1))
    done

    mv "$dest" "$backup"
    log_change "Backed up $(format_config_home_path "$dest") -> $(format_config_home_path "$backup")"
}

# Symlink a single config file: link_config_file <src_file> <dest_file>
link_config_file() {
    local src="$1"
    local dest="$2"

    if [[ ! -f "$src" ]]; then
        log "  WARNING: config file not found: $src"
        return 0
    fi

    local target_dir
    target_dir="$(dirname "$dest")"
    local file_name
    file_name="$(basename "$dest")"
    local display_dest
    display_dest="$(format_config_home_path "$dest")"

    mkdir -p "$target_dir"

    if [[ -L "$dest" ]]; then
        local current_target
        current_target="$(readlink "$dest")"
        if [[ "$current_target" == "$src" ]]; then
            log_skip "$display_dest already linked"
            return 0
        fi

        # Use -n so ln replaces the symlink itself even if it points to a directory.
        ln -sfn "$src" "$dest"
        log_change "Updated $display_dest -> $src (was $current_target)"
        return 0
    fi

    if [[ -e "$dest" ]]; then
        backup_config_collision "$dest" "$target_dir" "$file_name"
    fi

    ln -s "$src" "$dest"
    log_change "Linked $display_dest -> $src"
}

sync_configs_module() {
    if [[ ! -d "$CONFIGS_SRC" ]]; then
        log "  WARNING: config directory not found: $CONFIGS_SRC"
        return 0
    fi

    link_config_file "$CONFIGS_SRC/starship.toml"      "$HOME/.config/starship.toml"
    link_config_file "$CONFIGS_SRC/atuin/config.toml"  "$HOME/.config/atuin/config.toml"
    link_config_file "$CONFIGS_SRC/gh/config.yml"      "$HOME/.config/gh/config.yml"
    link_config_file "$CONFIGS_SRC/zed/settings.json"  "$HOME/.config/zed/settings.json"
    link_config_file "$CONFIGS_SRC/tmux/tmux.conf"     "$HOME/.tmux.conf"
}

sync_configs_module
