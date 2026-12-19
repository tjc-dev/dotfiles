#!/usr/bin/env bash
# ==============================================
# Module: Dotfiles (symlink to home directory)
# ==============================================
# Symlinks curated home dotfiles from dotfiles-home/ into $HOME:
#   - ~/.editorconfig
#   - ~/.gitconfig
#   - ~/.gitignore      (from dotfiles-home/.gitignore_global)
#   - ~/.hushlogin
#   - ~/.inputrc

REPO_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DOTFILES_DIR="$REPO_DIR/dotfiles-home"

# Fallback logging helpers if this script is run directly outside setup.sh
if ! declare -F log &>/dev/null; then
    log()        { echo "$1"; }
    log_change() { echo "  [CHANGED] $1"; }
    log_skip()   { :; }
fi

format_dotfile_home_path() {
    local path="$1"
    if [[ "$path" == "$HOME"/* ]]; then
        printf '~/%s' "${path#"$HOME"/}"
    else
        printf '%s' "$path"
    fi
}

# Back up a colliding real file or directory into ~/.dotfiles-backups/
backup_dotfile_collision() {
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
    log_change "Backed up $(format_dotfile_home_path "$dest") -> $(format_dotfile_home_path "$backup")"
}

# Symlink a single dotfile: link_dotfile <src_file> <dest_file>
link_dotfile() {
    local src="$1"
    local dest="$2"

    if [[ ! -e "$src" ]]; then
        log "  WARNING: dotfile not found: $src"
        return 0
    fi

    local target_dir
    target_dir="$(dirname "$dest")"
    local file_name
    file_name="$(basename "$dest")"
    local display_dest
    display_dest="$(format_dotfile_home_path "$dest")"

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
        backup_dotfile_collision "$dest" "$target_dir" "$file_name"
    fi

    ln -s "$src" "$dest"
    log_change "Linked $display_dest -> $src"
}

sync_dotfiles_module() {
    if [[ ! -d "$DOTFILES_DIR" ]]; then
        log "  WARNING: dotfiles directory not found: $DOTFILES_DIR"
        return 0
    fi

    # Simple dotfiles (dotfiles-home/<name> -> ~/<name>)
    local simple_files=(
        .editorconfig
        .gitconfig
        .hushlogin
        .inputrc
    )

    local file
    for file in "${simple_files[@]}"; do
        link_dotfile "$DOTFILES_DIR/$file" "$HOME/$file"
    done

    # Global gitignore (stored as .gitignore_global to avoid clashing with repo .gitignore)
    link_dotfile "$DOTFILES_DIR/.gitignore_global" "$HOME/.gitignore"
}

sync_dotfiles_module
