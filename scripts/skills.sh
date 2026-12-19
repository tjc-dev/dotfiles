#!/usr/bin/env bash
# ==============================================
# Module: Cross-agent skills (symlink per skill)
# ==============================================
# Links each skill directory in skills/<name>/ (containing SKILL.md) into
# each coding agent's global skills directory without touching tool-managed
# or vendor skills that live alongside them:
#   - ~/.agents/skills         (Codex, Antigravity)
#   - ~/.gemini/config/skills  (Antigravity)
#   - ~/.claude/skills         (Claude Code)

REPO_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
SKILLS_SRC="$REPO_DIR/skills"

# Fallback logging helpers if this script is run directly outside setup.sh
if ! declare -F log &>/dev/null; then
    log()        { echo "$1"; }
    log_change() { echo "  [CHANGED] $1"; }
    log_skip()   { :; }
fi

format_home_path() {
    local path="$1"
    if [[ "$path" == "$HOME"/* ]]; then
        printf '~/%s' "${path#"$HOME"/}"
    else
        printf '%s' "$path"
    fi
}

# Back up a colliding real file or directory outside agent skill scan roots
# so agents never discover backup copies as duplicate skills.
backup_skill_collision() {
    local dest="$1"
    local target_dir="$2"
    local skill_name="$3"

    local target_rel="${target_dir#"$HOME"/}"
    if [[ "$target_rel" == "$target_dir" ]]; then
        target_rel="$(basename "$target_dir")"
    fi

    local backup_root="$HOME/.dotfiles-backups/$target_rel"
    mkdir -p "$backup_root"

    local timestamp
    timestamp="$(date +%Y%m%d_%H%M%S)"
    local backup="$backup_root/${skill_name}.backup.${timestamp}"

    # Avoid overwriting a backup created within the same second
    local suffix=1
    while [[ -e "$backup" || -L "$backup" ]]; do
        backup="$backup_root/${skill_name}.backup.${timestamp}.${suffix}"
        suffix=$((suffix + 1))
    done

    mv "$dest" "$backup"
    log_change "Backed up $(format_home_path "$dest") -> $(format_home_path "$backup")"
}

# Symlink a single skill directory: link_skill <src_dir> <target_dir>
link_skill() {
    local src="$1"
    local target_dir="$2"
    local skill_name
    skill_name="$(basename "$src")"
    local dest="$target_dir/$skill_name"
    local display_dest
    display_dest="$(format_home_path "$dest")"

    mkdir -p "$target_dir"

    if [[ -L "$dest" ]]; then
        local current_target
        current_target="$(readlink "$dest")"
        if [[ "$current_target" == "$src" ]]; then
            log_skip "$display_dest already linked"
            return 0
        fi

        # Use -n so ln replaces the symlink instead of creating a nested link
        # inside the directory the existing symlink points to.
        ln -sfn "$src" "$dest"
        log_change "Updated $display_dest -> $src (was $current_target)"
        return 0
    fi

    if [[ -e "$dest" ]]; then
        backup_skill_collision "$dest" "$target_dir" "$skill_name"
    fi

    ln -s "$src" "$dest"
    log_change "Linked $display_dest -> $src"
}

# Remove broken symlinks that point into this repo's skills/ directory
# (for example, after a personal skill is renamed or deleted from dotfiles).
# Never touches real directories, vendor skills, or external symlinks.
prune_stale_skill_links() {
    local target_dir="$1"
    [[ -d "$target_dir" ]] || return 0

    local entry
    for entry in "$target_dir"/*; do
        [[ -L "$entry" ]] || continue
        local link_target
        link_target="$(readlink "$entry")"
        if [[ "$link_target" == "$SKILLS_SRC"/* ]] && [[ ! -e "$entry" ]]; then
            rm "$entry"
            log_change "Removed stale skill link $(format_home_path "$entry")"
        fi
    done
}

sync_skills_module() {
    if [[ ! -d "$SKILLS_SRC" ]]; then
        log "  WARNING: skills directory not found: $SKILLS_SRC"
        return 0
    fi

    # Target skill directories for each coding agent.
    # Codex natively discovers ~/.agents/skills/, so ~/.codex/skills/ is left
    # untouched (preserving ~/.codex/skills/.system).
    local skill_targets=(
        "$HOME/.agents/skills"
        "$HOME/.claude/skills"
        "$HOME/.gemini/config/skills"
    )

    local skill_dirs=()
    local skill_dir
    for skill_dir in "$SKILLS_SRC"/*/; do
        [[ -d "$skill_dir" ]] || continue
        skill_dir="${skill_dir%/}"
        if [[ -f "$skill_dir/SKILL.md" ]]; then
            skill_dirs+=("$skill_dir")
        else
            log "  WARNING: Skipping skills/$(basename "$skill_dir") (missing SKILL.md)"
        fi
    done

    local target_dir
    for target_dir in "${skill_targets[@]}"; do
        if [[ ${#skill_dirs[@]} -gt 0 ]]; then
            for skill_dir in "${skill_dirs[@]}"; do
                link_skill "$skill_dir" "$target_dir"
            done
        fi
        prune_stale_skill_links "$target_dir"
    done

    if [[ ${#skill_dirs[@]} -eq 0 ]]; then
        log "  No skills found in $SKILLS_SRC"
    fi
}

sync_skills_module
