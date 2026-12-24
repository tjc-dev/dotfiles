# macOS dotfiles

Unified, idempotent macOS setup for Homebrew packages, home dotfiles, tool configs, Tern settings and plugins, macOS defaults, Ghostty, zsh, personal coding agent skills, and shared global agent instructions.

## Setup

Run the bootstrapper interactively, run every module at once, or run a single module:

```sh
./setup.sh              # Prompt before each module
./setup.sh --all        # Run all modules non-interactively
./setup.sh --dotfiles   # Run only the home dotfiles module
./setup.sh --configs    # Run only the tool configs module
./setup.sh --tern       # Run only the Tern settings and plugins module
./setup.sh --zsh        # Run only the zsh module
./setup.sh --skills     # Run only the cross-agent skills module
./setup.sh --agents     # Run only the global agent instructions module
```

Available module flags: `--brew`, `--dotfiles`, `--configs`, `--tern`, `--macos`, `--ghostty`, `--zsh`, `--skills`, `--agents`.

## Home dotfiles

Curated home-directory dotfiles live in `dotfiles-home/` and are symlinked into `~/` by `./setup.sh --dotfiles`:

| Source | Target path |
| --- | --- |
| `dotfiles-home/.editorconfig` | `~/.editorconfig` |
| `dotfiles-home/.gitconfig` | `~/.gitconfig` |
| `dotfiles-home/.gitignore_global` | `~/.gitignore` |
| `dotfiles-home/.hushlogin` | `~/.hushlogin` |
| `dotfiles-home/.inputrc` | `~/.inputrc` |

### Machine-local Git overrides

`dotfiles-home/.gitconfig` sets shared defaults (`init.defaultBranch = main`, `core.autocrlf = input`, `core.excludesfile = ~/.gitignore`, aliases, color, and diff settings) and includes `~/.gitconfig.local` at the bottom. Put per-machine identity and optional commit signing in `~/.gitconfig.local` so personal details stay out of version control:

```gitconfig
[user]
    name = Your Name
    email = you@example.com
```

## Tool configs

Sanitized CLI and editor configs live in `config/` and are symlinked file-by-file by `./setup.sh --configs`:

| Source | Target path | Tool |
| --- | --- | --- |
| `config/starship.toml` | `~/.config/starship.toml` | Starship prompt |
| `config/atuin/config.toml` | `~/.config/atuin/config.toml` | Atuin shell history |
| `config/gh/config.yml` | `~/.config/gh/config.yml` | GitHub CLI |
| `config/zed/settings.json` | `~/.config/zed/settings.json` | Zed editor |
| `config/tmux/tmux.conf` | `~/.tmux.conf` | tmux |

Each file is symlinked individually instead of replacing its parent directory so local auth and state files (such as `~/.config/gh/hosts.yml`, Atuin databases/sessions, and Zed local state) stay untouched and untracked.

## Tern settings and plugins

Tern preferences and plugins live under `~/Library/Application Support/Tern`. Running `./setup.sh --tern` (or `--all`) links the shared settings and plugin packages:

| Source | Target path |
| --- | --- |
| `tern/settings.json` | `~/Library/Application Support/Tern/settings.json` |
| `tern/plugins/agent-status` | `~/Library/Application Support/Tern/plugins/agent-status` |
| `tern/plugins/git-toggle` | `~/Library/Application Support/Tern/plugins/git-toggle` |

`settings.json` keeps Tern preferences (`tab_activity` included). Tern's per-window and last-used view state stays in its separate `state.json` and is not tracked. Each package directory under `tern/plugins/` containing a `plugin.toml` is linked as a whole directory into the plugins folder; add another package there and rerun setup to install it.

Existing real settings or plugin directories are backed up to `~/.dotfiles-backups/` before linking, and a symlink pointing elsewhere is repointed cleanly. Broken plugin symlinks into `tern/plugins/` are removed.

## Zsh configuration

Running `./setup.sh --zsh` ensures Oh My Zsh is installed, symlinks `zsh/.zprofile` to `~/.zprofile` and `zsh/.zshenv` to `~/.zshenv`, and maintains a managed block inside `~/.zshrc` built from `zsh/*.zsh` (`01-path.zsh` through `06-functions.zsh`) while preserving any lines outside the markers.

## Backups and idempotency

All symlink modules (`--dotfiles`, `--configs`, `--zsh`, `--skills`, `--agents`) are safe to re-run at any time:

- Missing parent directories are created automatically.
- Existing symlinks that already point to the target file are skipped.
- Existing symlinks pointing elsewhere are repointed cleanly (`ln -sfn`).
- Existing non-symlink files or directories are moved to `~/.dotfiles-backups/` before linking so backup copies stay outside active config directories.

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
| `~/.agents/skills/<name>` | Codex, Antigravity, Oh My Pi (`omp`) |
| `~/.gemini/config/skills/<name>` | Antigravity |
| `~/.claude/skills/<name>` | Claude Code |

Codex and Oh My Pi (`omp`) natively discover `~/.agents/skills/`, so no separate skills symlink is needed for `omp` and setup leaves `~/.codex/skills/` untouched (preserving `~/.codex/skills/.system`).

Each skill directory is symlinked individually instead of replacing the parent skills folder. Tool-managed and vendor skills that live in those directories (such as AWS CLI skills, Orca, Paseo, Helmor, Solana, and lockfiles) stay untouched.

Setup is safe to re-run at any time:

- Missing target parent directories are created automatically.
- Existing symlinks that already point to `skills/<name>` are skipped.
- Existing symlinks pointing elsewhere are repointed cleanly.
- Existing non-symlink files or directories with the same skill name are moved to `~/.dotfiles-backups/` (outside agent skill scan roots so agents do not load backups as duplicate skills) before linking.
- Broken symlinks pointing into this repository's `skills/` directory are removed automatically when you delete or rename a skill.

### Adding, editing, or removing a skill

1. Create a directory under `skills/<skill-name>/` with a `SKILL.md` file containing YAML frontmatter (`name` and `description`).
2. Run `./setup.sh --skills` to link the new skill across Antigravity, Claude Code, Codex, and Oh My Pi (`omp`).
3. To edit a skill, update `skills/<skill-name>/SKILL.md` directly. All four agents read through the symlinks immediately without re-running setup.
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
| `~/.omp/agent/AGENTS.md` | Oh My Pi (`omp`) |

Antigravity automatically discovers standalone global rules in `~/.gemini/config/AGENTS.md` (alongside `~/.gemini/config/skills/`) and deduplicates rules by resolved file path. Oh My Pi (`omp`) reads global instructions from `~/.omp/agent/AGENTS.md` and natively discovers skills in `~/.agents/skills/`, so no separate skills symlink is needed for `omp`.

When `omp` is on `PATH`, setup configures it to favor delegation and look for tasks that can run in parallel. Automatic task splitting requires a native judge model. Each subagent can use a separate checkout, model, and reasoning effort. The terminal lists all running subagents and shows their models and current activity.

Setup is safe to re-run at any time:

- Missing target parent directories are created automatically.
- Existing symlinks that already point to `agents/AGENTS.md` are skipped.
- Existing symlinks pointing elsewhere are repointed cleanly.
- Existing non-symlink files are moved to `~/.dotfiles-backups/` before linking so backup copies stay outside agent config directories.

### Updating global instructions

Edit `agents/AGENTS.md` directly. Claude Code, Codex, Antigravity, and Oh My Pi (`omp`) all read through the symlinks immediately without re-running setup.
