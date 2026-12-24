#!/usr/bin/env bash
# ==============================================
# Module: Global agent instructions (AGENTS.md)
# ==============================================
# Symlinks the canonical agents/AGENTS.md file into each coding agent's
# global instruction path:
#   - ~/.claude/CLAUDE.md         (Claude Code)
#   - ~/.codex/AGENTS.md          (Codex)
#   - ~/.gemini/config/AGENTS.md  (Antigravity)
#   - ~/.omp/agent/AGENTS.md      (Oh My Pi / omp)

REPO_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
AGENTS_SRC="$REPO_DIR/agents/AGENTS.md"

# Fallback logging helpers if this script is run directly outside setup.sh
if ! declare -F log &>/dev/null; then
    log()        { echo "$1"; }
    log_change() { echo "  [CHANGED] $1"; }
    log_skip()   { :; }
fi

format_agent_home_path() {
    local path="$1"
    if [[ "$path" == "$HOME"/* ]]; then
        printf '~/%s' "${path#"$HOME"/}"
    else
        printf '%s' "$path"
    fi
}

# Back up a colliding real file or directory outside agent config directories
# so agents never load backup copies alongside active instruction files.
backup_agent_file_collision() {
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
    log_change "Backed up $(format_agent_home_path "$dest") -> $(format_agent_home_path "$backup")"
}

# Symlink the global instruction file: link_agent_file <src_file> <dest_file>
link_agent_file() {
    local src="$1"
    local dest="$2"
    local target_dir
    target_dir="$(dirname "$dest")"
    local file_name
    file_name="$(basename "$dest")"
    local display_dest
    display_dest="$(format_agent_home_path "$dest")"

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
        backup_agent_file_collision "$dest" "$target_dir" "$file_name"
    fi

    ln -s "$src" "$dest"
    log_change "Linked $display_dest -> $src"
}

sync_agents_module() {
    if [[ ! -f "$AGENTS_SRC" ]]; then
        log "  WARNING: global agents file not found: $AGENTS_SRC"
        return 0
    fi

    # Global instruction file paths for each coding agent.
    # Antigravity loads standalone global rules from ~/.gemini/config/AGENTS.md
    # (its canonical global config dir, alongside ~/.gemini/config/skills/) and
    # deduplicates rules by resolved file path.
    local agent_targets=(
        "$HOME/.claude/CLAUDE.md"
        "$HOME/.codex/AGENTS.md"
        "$HOME/.gemini/config/AGENTS.md"
        "$HOME/.omp/agent/AGENTS.md"
    )

    local dest
    for dest in "${agent_targets[@]}"; do
        link_agent_file "$AGENTS_SRC" "$dest"
    done

    if command -v omp &>/dev/null; then
        omp config set task.perCallModel on
        omp config set task.showResolvedModelBadge true
        omp config set task.eager preferred
        omp config set task.autoParallel on
        omp config set task.isolation.enabled true
        omp config set task.enableEffort true
        omp config set display.pinnedAgents full
        omp config set display.subagentLivePreview true
    fi
}

sync_agents_module
