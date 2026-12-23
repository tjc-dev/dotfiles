#!/usr/bin/env bash
# ==============================================
# Module: Tern settings and plugins
# ==============================================
# Symlinks Tern's settings.json and each plugin package from tern/ into
# ~/Library/Application Support/Tern:
#   - settings.json
#   - plugins/agent-status/

REPO_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
TERN_SRC="$REPO_DIR/tern"
TERN_DEST="$HOME/Library/Application Support/Tern"

# Fallback logging helpers if this script is run directly outside setup.sh
if ! declare -F log &>/dev/null; then
    log()        { echo "$1"; }
    log_change() { echo "  [CHANGED] $1"; }
    log_skip()   { :; }
fi

format_tern_home_path() {
    local path="$1"
    if [[ "$path" == "$HOME"/* ]]; then
        printf '~/%s' "${path#"$HOME"/}"
    else
        printf '%s' "$path"
    fi
}

# Back up a colliding real file or directory into ~/.dotfiles-backups/
backup_tern_collision() {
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
    log_change "Backed up $(format_tern_home_path "$dest") -> $(format_tern_home_path "$backup")"
}

# Symlink a file or plugin directory: link_tern_path <src> <dest>
link_tern_path() {
    local src="$1"
    local dest="$2"

    if [[ ! -e "$src" ]]; then
        log "  WARNING: Tern path not found: $src"
        return 0
    fi

    local target_dir
    target_dir="$(dirname "$dest")"
    local file_name
    file_name="$(basename "$dest")"
    local display_dest
    display_dest="$(format_tern_home_path "$dest")"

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
        backup_tern_collision "$dest" "$target_dir" "$file_name"
    fi

    ln -s "$src" "$dest"
    log_change "Linked $display_dest -> $src"
}

# Remove broken symlinks that point into this repo's tern/plugins/ directory
# (for example, after a plugin is renamed or deleted from dotfiles).
prune_stale_plugin_links() {
    local target_dir="$1"
    [[ -d "$target_dir" ]] || return 0

    local entry
    for entry in "$target_dir"/*; do
        [[ -L "$entry" ]] || continue
        local link_target
        link_target="$(readlink "$entry")"
        if [[ "$link_target" == "$TERN_SRC/plugins"/* ]] && [[ ! -e "$entry" ]]; then
            rm "$entry"
            log_change "Removed stale plugin link $(format_tern_home_path "$entry")"
        fi
    done
}

sync_tern_module() {
    if [[ ! -d "$TERN_SRC" ]]; then
        log "  WARNING: Tern config directory not found: $TERN_SRC"
        return 0
    fi

    if [[ -f "$TERN_SRC/settings.json" ]]; then
        link_tern_path "$TERN_SRC/settings.json" "$TERN_DEST/settings.json"
    fi

    local plugins_dest="$TERN_DEST/plugins"
    mkdir -p "$plugins_dest"

    local plugin_dir
    for plugin_dir in "$TERN_SRC"/plugins/*/; do
        [[ -d "$plugin_dir" ]] || continue
        plugin_dir="${plugin_dir%/}"
        local plugin_name
        plugin_name="$(basename "$plugin_dir")"
        if [[ -f "$plugin_dir/plugin.toml" ]]; then
            link_tern_path "$plugin_dir" "$plugins_dest/$plugin_name"
        else
            log "  WARNING: Skipping tern/plugins/$plugin_name (missing plugin.toml)"
        fi
    done

    prune_stale_plugin_links "$plugins_dest"
}

sync_tern_module
