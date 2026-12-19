# Personal multi-agent setup

`./setup.sh` sets up a shared personal environment for all coding agents on one machine: one knowledge base, one global `AGENTS.md`, one shared skills directory, and shared team memory through [memoire](https://github.com/Ligerian-labs/memoire).

Use `./install.sh` if you only want the skills in one agent folder. Use `./setup.sh` when you run multiple agents (Claude Code, Codex, Antigravity, Vibe, Pi, OpenCode) and want them reading the same rules, skills and memory.

## What `./setup.sh` installs

1. **Knowledge base (`~/.kb`).** If absent, initialized from `skills/self-improving-kb/assets/kb` with `CLAUDE.md -> AGENTS.md` and a `main` Git branch. Pass `--kb-remote <url>` to clone an existing KB repository instead. Existing `~/.kb` directories are left alone.
2. **Global instructions (`~/AGENTS.md`).** Installed from `assets/AGENTS.md` with pointers to `~/.kb/index.md` and triggers for `memoire`, `self-improving-kb` and `unslop`. Linked to `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` and `~/.gemini/config/AGENTS.md`, plus `~/.vibe/AGENTS.md`, `~/.pi/agent/AGENTS.md` and `~/.config/opencode/AGENTS.md` when those agents are installed. An existing `~/AGENTS.md` is never overwritten; if it differs, `./setup.sh` warns so you can merge missing lines by hand.
3. **Shared skills (`~/.agents/skills/`).** Installs every skill in this repository, including `memoire`, plus links to any custom skills under `~/.kb/.agents/skills/`. Links each skill into `~/.claude/skills/` and points `~/.gemini/config/skills` at `~/.agents/skills` (or creates per-skill links when `~/.gemini/config/skills` is already a real directory). Codex, Vibe, Pi and OpenCode read `~/.agents/skills/` directly, and `./setup.sh` warns if a duplicate copy sits in `~/.codex/skills/`.
4. **memoire CLI and hooks.** In copy mode, when the `memoire` CLI is on `PATH`, `./setup.sh` installs the CLI's own `memoire` skill (falling back to the vendored `skills/memoire` when the CLI is absent). When the CLI supports `memoire memory context`, `./setup.sh` merges the `SessionStart` and `UserPromptSubmit` hooks into `~/.claude/settings.json` and `~/.codex/hooks.json` without duplicating existing registrations. Pass `--no-hooks` to skip hook registration.

## Usage

```sh
git clone https://github.com/Ligerian-labs/agent-skills
cd agent-skills
./setup.sh --link                 # symlink skills so `git pull` updates them
./setup.sh --check                # verify the setup without changing files
```

Common options:

```sh
./setup.sh                        # copy skills instead of symlinking
./setup.sh --force                # replace already-installed skills in ~/.agents/skills
./setup.sh --kb-remote <git-url>  # clone an existing KB repo into ~/.kb
./setup.sh --kb-dir ~/my-kb       # store the KB outside ~/.kb
./setup.sh --no-hooks             # skip memoire hook registration
```

## After running `./setup.sh`

1. Add a private Git remote to `~/.kb` if `./setup.sh` created a fresh local KB, so KB updates go through pull requests.
2. If you want shared team memory across sessions and machines, install the `memoire` CLI, sign in, and re-run `./setup.sh` to register its hooks:

```sh
cargo install --locked --git https://github.com/Ligerian-labs/memoire memoire-cli
memoire login --server https://app.memoire.network
./setup.sh --link
```

3. In Codex, open `/hooks` and trust the `memoire` hook.
4. Start a fresh agent session and run `./setup.sh --check`.
