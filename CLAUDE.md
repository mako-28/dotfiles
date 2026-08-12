# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Personal dotfiles managed with **GNU Stow**. Each top-level directory is a Stow *package* whose internal tree mirrors the target layout under `$HOME`. For example `zsh/.zshrc` symlinks to `~/.zshrc`, and `helix/.config/helix/config.toml` symlinks to `~/.config/helix/config.toml`.

Treat normal requests as changes to files under `agents/`. Unless the user explicitly specifies otherwise, the root `CLAUDE.md` is out of scope.

## Deploying changes

There is no install script. Symlinks are created/refreshed with `stow` from the repo root. **`-t ~` is required**: this repo is not directly under `$HOME`, so stow's default target (the parent of the stow dir, i.e. `~/src/github.com/mako-28/`) is wrong.

```sh
stow -t ~ zsh        # link a single package into $HOME
stow -t ~ */         # link all packages
stow -D -t ~ zsh     # remove (unlink) a package
stow -R -t ~ zsh     # restow (relink) after adding/removing files in a package
stow -n -v -t ~ zsh  # dry-run: print what would change, modify nothing
```

Run the dry-run first when stowing something new. Stow refuses to overwrite an existing *real* file (it errors with `neither a link nor a directory`), so migrating a file that already exists at the target means moving the original aside first.

Stow links at the *file* level for paths that already exist as real directories, so stowing into `~/.claude/` or `~/.config/opencode/` — which hold tool-generated state — creates only the individual symlinks and leaves everything else untouched.

Editing a file in this repo edits the live config through the symlink — no copy step. Adding a *new* file to an already-stowed package requires `stow -R -t ~ <pkg>` so the new path gets linked.

Package installs are tracked in `brew-list` (formulae) and `brew-cask-list` (casks); these are plain manifests, not lockfiles.

## Architecture conventions

- **XDG-first.** Config lives under `~/.config`, state under `~/.local/state`, data under `~/.local/share`, cache under `~/.cache`. These are exported in `zsh/.config/zsh/rc.zsh`. New tool configs should follow XDG paths, not dotfiles in `$HOME`.
- **Machine-local overrides are not committed.** Per-machine secrets/config are sourced from `~/.config/local/` and never live in the repo:
  - zsh: every `~/.config/local/zsh/*.zsh` is sourced last by `.zshrc`.
  - git: `~/.config/local/git/config` is `[include]`d at the end of `git/.config/git/config`.
  Put anything host-specific there rather than hardcoding it into a tracked file.

## Zsh configuration structure

`zsh/.zshrc` is the orchestrator and sources, in order:
1. `rc.zsh` (XDG vars, completion, history, shell options), `variables.zsh` (env/PATH), `aliases.zsh`, `functions.zsh`
2. **All** of `~/.config/zsh/tools/*.zsh` in filename order
3. Machine-local `~/.config/local/zsh/*.zsh`
4. `keybinds.zsh`

Tool fragments use a **numeric prefix to control load order** (`00-` first, `21-` last) — e.g. `00-homebrew.zsh` must set up Homebrew before later fragments that depend on PATH. Each fragment guards on the tool's presence (`if command -v <tool>`), so the same config works on machines missing a given tool. When adding a tool, create a new `NN-<tool>.zsh` and pick the prefix by dependency order.

## Agent instruction files (`agents` package)

The `agents` package holds the **global** instruction files read by coding agents:

| File | Read by |
|------|---------|
| `agents/.claude/CLAUDE.md` | Claude Code |
| `agents/.config/opencode/AGENTS.md` | opencode |

**The shared portion is duplicated verbatim between the two files on purpose. Do not "fix" this by keeping a single file and symlinking both paths.** Each tool needs its own tool-specific content (`CLAUDE.md` carries Compact Instructions and the Web Search workaround; opencode has no equivalent), so a single shared body does not fit. Duplication is the accepted cost: it makes drift visible in `git diff`, which is what these files are in the repo for. Before this package existed, both files lived outside version control and silently diverged.

When editing either file, apply changes to the shared portion of **both**, and verify they still match. The shared portion ends at a `<!-- END COMMON -->` marker, so this check does not break when the shared portion grows:

```sh
diff <(sed -n '1,/^<!-- END COMMON -->$/p' agents/.claude/CLAUDE.md) \
     <(sed -n '1,/^<!-- END COMMON -->$/p' agents/.config/opencode/AGENTS.md)
```

Keep the marker in both files. An earlier version of this check hardcoded a line count, which silently became a false positive the first time a line was added.

opencode also falls back to `~/.claude/CLAUDE.md` when `~/.config/opencode/AGENTS.md` is absent, so the second file is not strictly required — but it is linked explicitly so the dependency is not invisible.

Skill definitions live in the separate `skills` package. Unlike every other package, `skills` is **not** deployed with stow — see "Skill package (`skills`)" below for why and how.

## Skill package (`skills`)

Skills live flat at `skills/<name>/SKILL.md`. Every `SKILL.md` **must** start with YAML frontmatter containing `name` (matching its directory name) and `description`; a file without it is silently never loaded.

Deployment target convention for skills is `~/.agents/skills/<name>` (read by multiple tools) and `~/.claude/skills/<name>` (Claude Code).

This package is deployed with `skills/link.sh`, not `stow`, because both target directories already contain skills installed by other means (e.g. `crit`, `crit-cli` under `~/.agents/skills`) that stow's directory-level linking would conflict with. The script links each `skills/<name>` directory individually into both targets, skips paths already linked correctly (idempotent), and refuses to touch a target that isn't a symlink to this repo (existing real directory/file) or that already points elsewhere — it reports these as conflicts and exits non-zero rather than overwriting them.

Run it after adding/removing a skill directory:

```sh
skills/link.sh
```

## Git

`git/.config/git/config` defines workflow aliases worth knowing before scripting around git here:
- `git new <branch>` / `git up` / `git current` resolve the default branch from `origin/HEAD` dynamically (not hardcoded `main`/`master`).
- `git save` / `wip` / `wipe` are checkpoint commits; `save` uses `--no-verify`.
- `git wt` is **git-wt** (`k1low/tap/git-wt`), a worktree manager. Worktrees are created under `.worktrees/` (set via `[wt] basedir`). The zsh wrapper in `tools/20-git-wt.zsh` overrides the `git` function to `cd` into a new worktree after `git wt <branch>` (controlled by `wt.nocd` config). Do not edit worktree files from the parent checkout — operate inside each worktree directly (see `.worktrees/README.md`).
- `[wt] hook` symlinks a new worktree's `.log` to the main worktree's `.log`, so agent work logs stay in one place and survive worktree deletion. It only runs at *creation* time, so worktrees made with plain `git worktree add` need the link created manually: `ln -s "$(git worktree list --porcelain | sed -n '1s/^worktree //p')/.log" .log`. Two things in the hook are load-bearing and must not be "simplified": it uses an `if` statement rather than `&&` chaining, because a non-zero hook exit makes `git wt` itself fail — with `&&` every repo *without* a `.log` would break; and it tests `[ ! -L ]` alongside `[ ! -e ]`, because `-e` follows the link and so cannot see a broken symlink. `.gitignore` deliberately says `.log` without a trailing slash: `.log/` matches only directories and would leave the symlink showing up as untracked.
- difftastic integration: `git dl` / `ds` / `dd` use `difft` as the external diff.
