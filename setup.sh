#!/usr/bin/env bash
# shellcheck disable=SC2088 # "~/..." in messages and templates is literal display text
# Set up a personal multi-agent environment from this repository:
#   - ~/.kb: reviewed knowledge base (initialized from the template, or cloned with --kb-remote)
#   - ~/AGENTS.md: canonical global instructions linked into Claude Code, Codex, Antigravity,
#     and optional agents (Vibe, Pi, OpenCode) when present
#   - ~/.agents/skills/: shared skills directory (including memoire and any ~/.kb/.agents/skills/),
#     linked into Claude Code and Antigravity
#   - memoire hooks for Claude Code and Codex when the memoire CLI supports `memory context`
#
# Safe to re-run: existing files, repositories and differing links are kept and reported.
#
# Usage:
#   ./setup.sh                    install with copied skills
#   ./setup.sh --link             symlink repo skills so `git pull` updates them
#   ./setup.sh --force            replace already-installed skills in ~/.agents/skills
#   ./setup.sh --kb-dir PATH      use PATH instead of ~/.kb
#   ./setup.sh --kb-remote URL    clone an existing KB repo when ~/.kb is absent
#   ./setup.sh --no-hooks         skip memoire hook registration
#   ./setup.sh --check            verify the setup without modifying anything
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KB_DIR="$HOME/.kb"
KB_REMOTE=""
MODE="copy"
FORCE=0
NO_HOOKS=0
CHECK_ONLY=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --link) MODE="link"; shift ;;
    --force) FORCE=1; shift ;;
    --kb-dir)
      [[ $# -ge 2 ]] || { echo "error: --kb-dir needs a path" >&2; exit 2; }
      KB_DIR="$2"
      shift 2
      ;;
    --kb-remote)
      [[ $# -ge 2 ]] || { echo "error: --kb-remote needs a URL" >&2; exit 2; }
      KB_REMOTE="$2"
      shift 2
      ;;
    --no-hooks) NO_HOOKS=1; shift ;;
    --check) CHECK_ONLY=1; shift ;;
    -h|--help)
      sed -n '3,20p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "error: unknown option $1" >&2
      exit 2
      ;;
  esac
done

info() { printf '[setup] %s\n' "$*"; }
warn() { printf '[setup] WARNING: %s\n' "$*" >&2; }
has() { command -v "$1" >/dev/null 2>&1; }

if [[ ${EUID:-$(id -u)} -eq 0 && ${ALLOW_ROOT:-0} -ne 1 ]]; then
  echo "Run as the user the agents run as, not root." >&2
  exit 1
fi

# Display form of KB_DIR for AGENTS.md (keeps ~/.kb/ portable when using default).
kb_display_path() {
  if [[ $KB_DIR == "$HOME/.kb" ]]; then
    printf '~/.kb/'
  else
    printf '%s/' "${KB_DIR%/}"
  fi
}

# Creates symlink path -> target when absent; keeps differing paths unless --force is used
# for managed skill links.
ensure_link() {
  local target="$1" path="$2" allow_force="${3:-0}"
  if [[ -L $path ]]; then
    local current
    current="$(readlink "$path")"
    if [[ $current == "$target" ]]; then
      return 0
    fi
    if [[ $allow_force -eq 1 && $FORCE -eq 1 ]]; then
      rm -f "$path"
      ln -s "$target" "$path"
      return 0
    fi
    warn "kept existing $path -> $current (expected $target)"
    return 0
  fi
  if [[ -e $path ]]; then
    if [[ $allow_force -eq 1 && $FORCE -eq 1 ]]; then
      rm -rf "$path"
      ln -s "$target" "$path"
      return 0
    fi
    warn "kept existing $path (real file/directory; expected link to $target)"
    return 0
  fi
  mkdir -p "$(dirname "$path")"
  ln -s "$target" "$path"
}

merge_hooks() {
  local settings_path="$1" fragment_path="$2" message="$3"
  python3 - "$settings_path" "$fragment_path" "$message" <<'PY'
import json
import os
import sys

path, source, message = sys.argv[1:4]
with open(source, encoding="utf-8") as fh:
    wanted = json.load(fh)

if os.path.exists(path) and os.path.getsize(path) > 0:
    with open(path, encoding="utf-8") as fh:
        try:
            current = json.load(fh)
        except json.JSONDecodeError as exc:
            print(f"[setup] WARNING: {path} is not valid JSON ({exc}); skipped hook merge", file=sys.stderr)
            sys.exit(1)
else:
    current = {}

if not isinstance(current, dict):
    print(f"[setup] WARNING: {path} must hold a JSON object; skipped hook merge", file=sys.stderr)
    sys.exit(1)

hooks = current.setdefault("hooks", {})
changed = not os.path.exists(path) or os.path.getsize(path) == 0

for event, groups in wanted["hooks"].items():
    existing_groups = hooks.get(event, [])
    present = {
        h.get("command", "")
        for g in existing_groups
        for h in g.get("hooks", [])
        if isinstance(g, dict) and isinstance(h, dict)
    }
    # Treat a custom memoire_context.py launcher as already handling memoire context
    # so we never register a second hook on the same event.
    has_memoire_context = any(
        "memoire memory context" in cmd or "memoire_context.py" in cmd
        for cmd in present
    )
    for group in groups:
        wanted_cmds = [h.get("command", "") for h in group.get("hooks", [])]
        if any("memoire memory context" in cmd for cmd in wanted_cmds) and has_memoire_context:
            continue
        if any(cmd not in present for cmd in wanted_cmds):
            hooks.setdefault(event, []).append(group)
            changed = True

if changed:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(current, fh, indent=2, ensure_ascii=False)
        fh.write("\n")
    print(f"[setup] {message} ({path})")
PY
}

has_memoire_hook() {
  local settings_path="$1"
  [[ -f $settings_path ]] && grep -qE 'memoire memory context|memoire_context\.py' "$settings_path"
}

run_check() {
  local failures=0
  ok() { printf '  ok    %s\n' "$*"; }
  fail() { printf '  FAIL  %s\n' "$*"; failures=$((failures + 1)); }
  note() { printf '  info  %s\n' "$*"; }
  check() {
    local label="$1" failure="$2"
    shift 2
    if "$@"; then ok "$label"; else fail "$failure"; fi
  }

  echo "Knowledge base and global instructions"
  check "$KB_DIR/index.md" "$KB_DIR/index.md is missing" test -f "$KB_DIR/index.md"
  check "$KB_DIR/AGENTS.md" "$KB_DIR/AGENTS.md is missing" test -f "$KB_DIR/AGENTS.md"
  check "~/AGENTS.md" "~/AGENTS.md is missing" test -f "$HOME/AGENTS.md"
  check "~/AGENTS.md points to the KB index" "~/AGENTS.md does not mention index.md" grep -qF 'index.md' "$HOME/AGENTS.md"
  check "~/AGENTS.md includes memoire trigger" "~/AGENTS.md lacks memoire trigger" grep -qF 'memoire' "$HOME/AGENTS.md"
  check "~/AGENTS.md includes self-improving-kb trigger" "~/AGENTS.md lacks self-improving-kb trigger" grep -qF 'self-improving-kb' "$HOME/AGENTS.md"

  local path target
  for pair in \
    "$HOME/.claude/CLAUDE.md:../AGENTS.md" \
    "$HOME/.codex/AGENTS.md:../AGENTS.md" \
    "$HOME/.gemini/config/AGENTS.md:../../AGENTS.md"; do
    path="${pair%%:*}"
    target="${pair#*:}"
    check "$path -> $target" "$path does not link to $target" test "$(readlink "$path" 2>/dev/null || true)" = "$target"
  done

  for pair in \
    "$HOME/.vibe/AGENTS.md:../AGENTS.md" \
    "$HOME/.pi/agent/AGENTS.md:../../AGENTS.md" \
    "$HOME/.config/opencode/AGENTS.md:../../AGENTS.md"; do
    path="${pair%%:*}"
    target="${pair#*:}"
    if [[ -d "$(dirname "$path")" ]]; then
      check "$path -> $target" "$path does not link to $target" test "$(readlink "$path" 2>/dev/null || true)" = "$target"
    fi
  done

  echo "Skills"
  local src name shared skill_count=0
  for src in "$REPO_DIR"/skills/*/; do
    [[ -d $src ]] || continue
    name="$(basename "$src")"
    shared="$HOME/.agents/skills/$name/SKILL.md"
    skill_count=$((skill_count + 1))
    if [[ ! -f $shared ]]; then
      fail "$shared does not resolve"
      continue
    fi
    for path in "$HOME/.claude/skills/$name/SKILL.md" "$HOME/.gemini/config/skills/$name/SKILL.md"; do
      if [[ ! -f $path ]]; then
        fail "$path does not resolve"
      elif [[ ! $path -ef $shared ]]; then
        fail "$path is a different copy from $shared"
      fi
    done
    if [[ -e "$HOME/.codex/skills/$name" || -L "$HOME/.codex/skills/$name" ]]; then
      fail "$HOME/.codex/skills/$name duplicates $HOME/.agents/skills/$name"
    fi
  done
  check "$skill_count skills checked across ~/.agents, ~/.claude and ~/.gemini/config" "no skills found under $REPO_DIR/skills" test "$skill_count" -gt 0

  if [[ -d "$KB_DIR/.agents/skills" ]]; then
    local kb_count=0
    for src in "$KB_DIR"/.agents/skills/*/; do
      [[ -d $src ]] || continue
      name="$(basename "$src")"
      kb_count=$((kb_count + 1))
      shared="$HOME/.agents/skills/$name/SKILL.md"
      check "KB skill $name resolves" "$shared does not resolve" test -f "$shared"
    done
    if [[ $kb_count -gt 0 ]]; then
      ok "$kb_count custom KB skill(s) checked"
    fi
  fi

  echo "memoire"
  check "memoire skill installed" "~/.agents/skills/memoire/SKILL.md is missing" test -f "$HOME/.agents/skills/memoire/SKILL.md"
  if has memoire; then
    ok "memoire CLI $(command -v memoire)"
    if [[ $NO_HOOKS -eq 0 ]] && memoire memory context --help >/dev/null 2>&1; then
      check "Claude Code memoire hook" "~/.claude/settings.json has no memoire context hook" has_memoire_hook "$HOME/.claude/settings.json"
      check "Codex memoire hook" "~/.codex/hooks.json has no memoire context hook" has_memoire_hook "$HOME/.codex/hooks.json"
    elif [[ $NO_HOOKS -eq 1 ]]; then
      note "hook checks skipped (--no-hooks)"
    else
      note "installed memoire CLI does not expose 'memoire memory context'; hook checks skipped"
    fi
    if memoire whoami >/dev/null 2>&1; then
      ok "memoire is logged in"
    else
      note "memoire is not logged in yet: memoire login --server https://app.memoire.network"
    fi
  else
    note "memoire CLI not installed yet (vendored skill is installed); install with: cargo install --locked --git https://github.com/Ligerian-labs/memoire memoire-cli"
  fi

  echo
  if [[ $failures -gt 0 ]]; then
    echo "$failures check(s) failed"
    return 1
  fi
  echo "All checks passed"
  return 0
}

if [[ $CHECK_ONLY -eq 1 ]]; then
  run_check
  exit $?
fi

# ── 1. Knowledge base (~/.kb) ──────────────────────────────────────
if [[ ! -e $KB_DIR ]]; then
  if [[ -n $KB_REMOTE ]]; then
    info "cloning knowledge base from $KB_REMOTE into $KB_DIR"
    if has jj; then
      jj git clone --colocate "$KB_REMOTE" "$KB_DIR"
    else
      git clone -q "$KB_REMOTE" "$KB_DIR"
    fi
  else
    info "initializing knowledge base at $KB_DIR from template"
    mkdir -p "$KB_DIR"
    cp -R "$REPO_DIR"/skills/self-improving-kb/assets/kb/. "$KB_DIR/"
    ensure_link AGENTS.md "$KB_DIR/CLAUDE.md"
    if has git; then
      git -C "$KB_DIR" init -q -b main
      if [[ -n "$(git -C "$KB_DIR" config user.name || true)" && -n "$(git -C "$KB_DIR" config user.email || true)" ]]; then
        git -C "$KB_DIR" add -A
        git -C "$KB_DIR" commit -q -m "chore: initialize knowledge base"
      else
        warn "initialized $KB_DIR without an initial commit (git user.name/user.email not set)"
      fi
    fi
    info "add a private Git remote to $KB_DIR so KB changes go through pull requests"
  fi
else
  info "kept existing knowledge base at $KB_DIR"
fi

# ── 2. Global agent instructions (~/AGENTS.md + compatibility links) ─
mkdir -p "$HOME/.claude/skills" "$HOME/.codex" "$HOME/.agents/skills" "$HOME/.gemini/config"

rendered_agents="$(mktemp)"
trap 'rm -f "$rendered_agents"' EXIT
kb_label="$(kb_display_path)"
agents_template="$(<"$REPO_DIR/assets/AGENTS.md")"
printf '%s\n' "${agents_template//\~\/.kb\//$kb_label}" > "$rendered_agents"

if [[ ! -e "$HOME/AGENTS.md" ]]; then
  install -m 644 "$rendered_agents" "$HOME/AGENTS.md"
  info "installed ~/AGENTS.md"
elif ! cmp -s "$HOME/AGENTS.md" "$rendered_agents"; then
  warn "kept existing ~/AGENTS.md, which differs from assets/AGENTS.md: merge any missing triggers by hand"
fi

ensure_link ../AGENTS.md "$HOME/.claude/CLAUDE.md"
ensure_link ../AGENTS.md "$HOME/.codex/AGENTS.md"
ensure_link ../../AGENTS.md "$HOME/.gemini/config/AGENTS.md"

if [[ -d "$HOME/.vibe" ]] || has vibe; then
  ensure_link ../AGENTS.md "$HOME/.vibe/AGENTS.md"
fi
if [[ -d "$HOME/.pi" ]] || has pi; then
  ensure_link ../../AGENTS.md "$HOME/.pi/agent/AGENTS.md"
fi
if [[ -d "$HOME/.config/opencode" ]] || has opencode; then
  ensure_link ../../AGENTS.md "$HOME/.config/opencode/AGENTS.md"
fi

# ── 3. Shared skills (~/.agents/skills + agent links) ──────────────
install_repo_skill() {
  local name="$1" src="$2"
  local dst="$HOME/.agents/skills/$name"

  # Keep the memoire skill aligned with the installed CLI when copying.
  if [[ $name == "memoire" && $MODE == "copy" ]] && has memoire; then
    if [[ -L $dst ]]; then
      if [[ $FORCE -eq 1 ]]; then
        rm -f "$dst"
      else
        warn "kept existing symlink $dst -> $(readlink "$dst")"
        return 0
      fi
    fi
    if [[ ! -e $dst || $FORCE -eq 1 ]]; then
      if memoire skill install --dir "$HOME/.agents/skills" --force >/dev/null 2>&1; then
        info "installed memoire skill from installed memoire CLI"
        return 0
      fi
      warn "memoire skill install failed; falling back to vendored skills/memoire"
    else
      return 0
    fi
  fi

  if [[ $MODE == "link" ]]; then
    ensure_link "$src" "$dst" 1
    return 0
  fi

  if [[ -e $dst || -L $dst ]]; then
    if [[ $FORCE -ne 1 ]]; then
      if [[ -L $dst ]] || ! diff -rq "$src" "$dst" >/dev/null 2>&1; then
        warn "kept existing $dst (use --force to replace)"
      fi
      return 0
    fi
    rm -rf "$dst"
  fi
  cp -R "$src" "$dst"
}

for src in "$REPO_DIR"/skills/*/; do
  [[ -d $src ]] || continue
  name="$(basename "$src")"
  install_repo_skill "$name" "${src%/}"
done

# Link custom skills maintained inside the user's own KB, if any.
if [[ -d "$KB_DIR/.agents/skills" ]]; then
  for src in "$KB_DIR"/.agents/skills/*/; do
    [[ -d $src ]] || continue
    name="$(basename "$src")"
    ensure_link "${src%/}" "$HOME/.agents/skills/$name" 1
  done
fi

# Wire Claude Code, Antigravity, and check Codex duplicates.
agy_skills="$HOME/.gemini/config/skills"
if [[ -d $agy_skills && ! -L $agy_skills ]]; then
  agy_is_real_dir=1
else
  agy_is_real_dir=0
  ensure_link ../../.agents/skills "$agy_skills"
fi

for shared in "$HOME"/.agents/skills/*/; do
  [[ -d $shared ]] || continue
  name="$(basename "$shared")"
  ensure_link "$HOME/.agents/skills/$name" "$HOME/.claude/skills/$name" 1
  if [[ $agy_is_real_dir -eq 1 ]]; then
    ensure_link "$HOME/.agents/skills/$name" "$agy_skills/$name" 1
  fi
  if [[ -e "$HOME/.codex/skills/$name" || -L "$HOME/.codex/skills/$name" ]]; then
    warn "$HOME/.codex/skills/$name duplicates $HOME/.agents/skills/$name (Codex reads both): remove it"
  fi
done

# ── 4. memoire hooks (Claude Code & Codex) ─────────────────────────
if [[ $NO_HOOKS -eq 0 ]]; then
  if has memoire && memoire memory context --help >/dev/null 2>&1; then
    if has python3; then
      merge_hooks "$HOME/.claude/settings.json" "$REPO_DIR/assets/memoire-hooks/claude.json" \
        "Claude Code memoire hooks added"
      merge_hooks "$HOME/.codex/hooks.json" "$REPO_DIR/assets/memoire-hooks/codex.json" \
        "Codex memoire hooks added (trust them in Codex with /hooks)"
    else
      warn "python3 is missing: skipped memoire hook merge"
    fi
    if ! memoire whoami >/dev/null 2>&1; then
      info "memoire has no login yet: memoire login --server https://app.memoire.network"
    fi
  elif has memoire; then
    warn "installed memoire CLI does not support 'memoire memory context'; upgrade to enable automatic hooks"
  else
    info "memoire skill is installed; install the CLI to enable shared memory and hooks:"
    info "  cargo install --locked --git https://github.com/Ligerian-labs/memoire memoire-cli"
    info "  memoire login --server https://app.memoire.network"
    info "  then re-run ./setup.sh"
  fi
fi

info "done; start a new agent session and run ./setup.sh --check to verify"
