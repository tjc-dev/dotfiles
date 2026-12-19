# macOS dotfiles

Unified, idempotent macOS setup for Homebrew packages, dotfiles, macOS defaults, Ghostty, zsh, personal coding agent skills, and shared global agent instructions.

## Setup

Run the bootstrapper interactively, run every module at once, or run a single module:

```sh
./setup.sh              # Prompt before each module
./setup.sh --all        # Run all modules non-interactively
./setup.sh --skills     # Run only the cross-agent skills module
./setup.sh --agents     # Run only the global agent instructions module
```

Available module flags: `--brew`, `--dotfiles`, `--macos`, `--ghostty`, `--zsh`, `--skills`, `--agents`.

## Cross-agent skills

Personal agent skills live in `skills/`, with one directory per skill containing a `SKILL.md` file (and any optional supporting files like `scripts/` or `references/`):

```text
skills/
├── plain-writing/
│   └── SKILL.md
└── readable-bulk-text/
    └── SKILL.md
```

### How linking works

Running `./setup.sh --skills` (or `./setup.sh --all`) creates per-skill symlinks from `skills/<name>` into each coding agent's global skills directory:

| Target path | Agents |
| --- | --- |
| `~/.agents/skills/<name>` | Codex, Antigravity |
| `~/.gemini/config/skills/<name>` | Antigravity |
| `~/.claude/skills/<name>` | Claude Code |

Codex natively discovers `~/.agents/skills/`, so setup leaves `~/.codex/skills/` untouched (preserving `~/.codex/skills/.system`).

Each skill directory is symlinked individually instead of replacing the parent skills folder. Tool-managed and vendor skills that live in those directories (such as AWS CLI skills, Orca, Paseo, Helmor, Solana, and lockfiles) stay untouched.

Setup is safe to re-run at any time:

- Missing target parent directories are created automatically.
- Existing symlinks that already point to `skills/<name>` are skipped.
- Existing symlinks pointing elsewhere are repointed cleanly.
- Existing non-symlink files or directories with the same skill name are moved to `~/.dotfiles-backups/` (outside agent skill scan roots so agents do not load backups as duplicate skills) before linking.
- Broken symlinks pointing into this repository's `skills/` directory are removed automatically when you delete or rename a skill.

### Adding, editing, or removing a skill

1. Create a directory under `skills/<skill-name>/` with a `SKILL.md` file containing YAML frontmatter (`name` and `description`).
2. Run `./setup.sh --skills` to link the new skill across Antigravity, Claude Code, and Codex.
3. To edit a skill, update `skills/<skill-name>/SKILL.md` directly. All three agents read through the symlinks immediately without re-running setup.
4. To remove a skill, delete `skills/<skill-name>/` and re-run `./setup.sh --skills` to prune the stale symlinks.

## Global agent instructions

Shared personal instructions for all coding agents live in `agents/AGENTS.md`. Keeping the canonical file under `agents/` (instead of the repository root) matches the repo's per-module layout and prevents agents working inside `dotfiles` from loading it as a project-level instruction file.

### How linking works

Running `./setup.sh --agents` (or `./setup.sh --all`) symlinks `agents/AGENTS.md` into each coding agent's global instruction path:

| Target path | Agent |
| --- | --- |
| `~/.claude/CLAUDE.md` | Claude Code |
| `~/.codex/AGENTS.md` | Codex |
| `~/.gemini/config/AGENTS.md` | Antigravity |

Antigravity automatically discovers standalone global rules in `~/.gemini/config/AGENTS.md` (alongside `~/.gemini/config/skills/`) and deduplicates rules by resolved file path.

Setup is safe to re-run at any time:

- Missing target parent directories are created automatically.
- Existing symlinks that already point to `agents/AGENTS.md` are skipped.
- Existing symlinks pointing elsewhere are repointed cleanly.
- Existing non-symlink files are moved to `~/.dotfiles-backups/` before linking so backup copies stay outside agent config directories.

### Updating global instructions

Edit `agents/AGENTS.md` directly. Claude Code, Codex, and Antigravity all read through the symlinks immediately without re-running setup.
