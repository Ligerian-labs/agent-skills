#!/usr/bin/env python3
"""Tests for setup.sh in isolated temporary HOME directories."""

from __future__ import annotations

import json
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO_DIR = Path(__file__).resolve().parent.parent
SETUP_SH = REPO_DIR / "setup.sh"
EXPECTED_SKILLS = sorted(p.name for p in (REPO_DIR / "skills").iterdir() if p.is_dir())


def make_env(home: Path, extra_bin: Path | None = None, include_system: bool = True) -> dict[str, str]:
    path_parts = []
    if extra_bin is not None:
        path_parts.append(str(extra_bin))
    if include_system:
        # Exclude user cargo/local bins so real memoire on the host does not leak into tests.
        path_parts.extend(["/usr/bin", "/bin", "/usr/sbin", "/sbin", "/opt/homebrew/bin", "/usr/local/bin"])
    env = {
        "HOME": str(home),
        "USER": os.environ.get("USER", "tester"),
        "PATH": ":".join(path_parts),
        "LANG": "C.UTF-8",
    }
    return env


def run_setup(args: list[str], env: dict[str, str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["bash", str(SETUP_SH), *args],
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )


def write_fake_memoire(bin_dir: Path) -> Path:
    bin_dir.mkdir(parents=True, exist_ok=True)
    script = bin_dir / "memoire"
    script.write_text(
        """#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  skill)
    shift
    if [[ "${1:-}" == "install" ]]; then
      shift
      dir=""
      while [[ $# -gt 0 ]]; do
        case "$1" in
          --dir) dir="$2"; shift 2 ;;
          --force) shift ;;
          *) shift ;;
        esac
      done
      mkdir -p "$dir/memoire"
      cat > "$dir/memoire/SKILL.md" <<'EOF'
---
name: memoire
description: Fake CLI memoire skill for tests.
---
# memoire
EOF
      exit 0
    fi
    ;;
  memory)
    if [[ "${2:-}" == "context" && "${3:-}" == "--help" ]]; then
      echo "Usage: memoire memory context --provider <claude|codex>"
      exit 0
    fi
    ;;
  whoami)
    echo '{"subject":"tester"}'
    exit 0
    ;;
esac
exit 1
""",
        encoding="utf-8",
    )
    script.chmod(script.stat().st_mode | stat.S_IXUSR)
    return script


class SetupTests(unittest.TestCase):
    def test_fresh_copy_install_and_check(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            home.mkdir()
            env = make_env(home)

            res = run_setup([], env)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)

            # KB initialized from template
            self.assertTrue((home / ".kb" / "index.md").is_file())
            self.assertTrue((home / ".kb" / "AGENTS.md").is_file())
            self.assertEqual(os.readlink(home / ".kb" / "CLAUDE.md"), "AGENTS.md")
            self.assertTrue((home / ".kb" / ".git").is_dir())

            # Global instructions and links
            agents_text = (home / "AGENTS.md").read_text(encoding="utf-8")
            self.assertIn("~/.kb/index.md", agents_text)
            self.assertIn("memoire", agents_text)
            self.assertIn("self-improving-kb", agents_text)
            self.assertEqual(os.readlink(home / ".claude" / "CLAUDE.md"), "../AGENTS.md")
            self.assertEqual(os.readlink(home / ".codex" / "AGENTS.md"), "../AGENTS.md")
            self.assertEqual(os.readlink(home / ".gemini" / "config" / "AGENTS.md"), "../../AGENTS.md")

            # Skills installed and linked
            self.assertIn("memoire", EXPECTED_SKILLS)
            for name in EXPECTED_SKILLS:
                self.assertTrue((home / ".agents" / "skills" / name / "SKILL.md").is_file())
                self.assertTrue((home / ".claude" / "skills" / name / "SKILL.md").is_file())
                self.assertTrue((home / ".gemini" / "config" / "skills" / name / "SKILL.md").is_file())

            # Verification passes
            chk = run_setup(["--check"], env)
            self.assertEqual(chk.returncode, 0, chk.stderr + chk.stdout)

    def test_link_mode_and_optional_agents(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            (home / ".vibe").mkdir(parents=True)
            (home / ".config" / "opencode").mkdir(parents=True)
            env = make_env(home)

            res = run_setup(["--link"], env)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)

            for name in EXPECTED_SKILLS:
                dst = home / ".agents" / "skills" / name
                self.assertTrue(dst.is_symlink())
                self.assertEqual(Path(os.readlink(dst)), REPO_DIR / "skills" / name)

            self.assertEqual(os.readlink(home / ".vibe" / "AGENTS.md"), "../AGENTS.md")
            self.assertEqual(os.readlink(home / ".config" / "opencode" / "AGENTS.md"), "../../AGENTS.md")

            chk = run_setup(["--check"], env)
            self.assertEqual(chk.returncode, 0, chk.stderr + chk.stdout)

    def test_idempotent_preserves_existing_files_and_real_agy_dir(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            (home / ".gemini" / "config" / "skills").mkdir(parents=True)
            (home / "AGENTS.md").write_text("# custom\n~/.kb/index.md\nmemoire\nself-improving-kb\n", encoding="utf-8")
            env = make_env(home)

            res = run_setup([], env)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            self.assertIn("kept existing ~/AGENTS.md", res.stderr)
            self.assertIn("# custom", (home / "AGENTS.md").read_text(encoding="utf-8"))

            # Real ~/.gemini/config/skills directory stays real and gets per-skill links.
            agy_dir = home / ".gemini" / "config" / "skills"
            self.assertTrue(agy_dir.is_dir() and not agy_dir.is_symlink())
            for name in EXPECTED_SKILLS:
                self.assertTrue((agy_dir / name).is_symlink())

            # Re-running is clean and passes --check.
            res2 = run_setup([], env)
            self.assertEqual(res2.returncode, 0, res2.stderr + res2.stdout)
            chk = run_setup(["--check"], env)
            self.assertEqual(chk.returncode, 0, chk.stderr + chk.stdout)

    def test_memoire_cli_skill_and_hooks_idempotent(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            fake_bin = Path(tmp) / "bin"
            (home / ".claude").mkdir(parents=True)
            (home / ".claude" / "settings.json").write_text('{"theme":"dark"}\n', encoding="utf-8")
            write_fake_memoire(fake_bin)
            env = make_env(home, extra_bin=fake_bin)

            res = run_setup([], env)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)

            # CLI skill was installed into ~/.agents/skills/memoire
            memoire_text = (home / ".agents" / "skills" / "memoire" / "SKILL.md").read_text(encoding="utf-8")
            self.assertIn("Fake CLI memoire skill", memoire_text)

            # Hooks merged into Claude and Codex while preserving existing keys
            claude_cfg = json.loads((home / ".claude" / "settings.json").read_text(encoding="utf-8"))
            self.assertEqual(claude_cfg["theme"], "dark")
            self.assertEqual(len(claude_cfg["hooks"]["SessionStart"]), 1)
            self.assertEqual(len(claude_cfg["hooks"]["UserPromptSubmit"]), 1)

            codex_cfg = json.loads((home / ".codex" / "hooks.json").read_text(encoding="utf-8"))
            self.assertEqual(len(codex_cfg["hooks"]["SessionStart"]), 1)
            self.assertEqual(len(codex_cfg["hooks"]["UserPromptSubmit"]), 1)

            # Re-running does not duplicate hook entries
            res2 = run_setup([], env)
            self.assertEqual(res2.returncode, 0, res2.stderr + res2.stdout)
            claude_cfg2 = json.loads((home / ".claude" / "settings.json").read_text(encoding="utf-8"))
            self.assertEqual(len(claude_cfg2["hooks"]["SessionStart"]), 1)

            chk = run_setup(["--check"], env)
            self.assertEqual(chk.returncode, 0, chk.stderr + chk.stdout)

    def test_no_hooks_flag_skips_hook_merge(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            fake_bin = Path(tmp) / "bin"
            home.mkdir()
            write_fake_memoire(fake_bin)
            env = make_env(home, extra_bin=fake_bin)

            res = run_setup(["--no-hooks"], env)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            self.assertFalse((home / ".claude" / "settings.json").exists())
            self.assertFalse((home / ".codex" / "hooks.json").exists())

            chk = run_setup(["--no-hooks", "--check"], env)
            self.assertEqual(chk.returncode, 0, chk.stderr + chk.stdout)

    def test_kb_remote_clones_and_links_custom_kb_skills(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            seed = root / "seed"
            bare = root / "remote.git"
            home = root / "home"
            seed.mkdir()
            home.mkdir()

            (seed / "index.md").write_text("# KB\n", encoding="utf-8")
            (seed / "AGENTS.md").write_text("# AGENTS\n", encoding="utf-8")
            custom_skill = seed / ".agents" / "skills" / "custom-team-skill"
            custom_skill.mkdir(parents=True)
            (custom_skill / "SKILL.md").write_text(
                "---\nname: custom-team-skill\ndescription: Custom test skill.\n---\n# Custom\n",
                encoding="utf-8",
            )

            git_env = {
                **make_env(home),
                "GIT_AUTHOR_NAME": "Test",
                "GIT_AUTHOR_EMAIL": "test@example.com",
                "GIT_COMMITTER_NAME": "Test",
                "GIT_COMMITTER_EMAIL": "test@example.com",
            }
            subprocess.run(["git", "init", "-q", "-b", "main", str(seed)], env=git_env, check=True)
            subprocess.run(["git", "-C", str(seed), "add", "-A"], env=git_env, check=True)
            subprocess.run(["git", "-C", str(seed), "commit", "-q", "-m", "init"], env=git_env, check=True)
            subprocess.run(["git", "clone", "--bare", "-q", str(seed), str(bare)], env=git_env, check=True)

            res = run_setup(["--kb-remote", str(bare)], git_env)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)

            self.assertTrue((home / ".agents" / "skills" / "custom-team-skill" / "SKILL.md").is_file())
            self.assertTrue((home / ".claude" / "skills" / "custom-team-skill" / "SKILL.md").is_file())
            chk = run_setup(["--check"], git_env)
            self.assertEqual(chk.returncode, 0, chk.stderr + chk.stdout)

    def test_codex_duplicate_fails_check(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            home.mkdir()
            env = make_env(home)

            res = run_setup([], env)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)

            dup = home / ".codex" / "skills" / "memoire"
            dup.mkdir(parents=True)
            (dup / "SKILL.md").write_text("dup\n", encoding="utf-8")

            chk = run_setup(["--check"], env)
            self.assertNotEqual(chk.returncode, 0)
            self.assertIn("duplicates", chk.stdout)

    def test_help_kb_dir_and_force_replace(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            custom_kb = Path(tmp) / "my-kb"
            home.mkdir()
            env = make_env(home)

            help_res = run_setup(["--help"], env)
            self.assertEqual(help_res.returncode, 0)
            self.assertNotIn("shellcheck", help_res.stdout)
            self.assertIn("--check", help_res.stdout)

            res = run_setup(["--kb-dir", str(custom_kb)], env)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            self.assertTrue((custom_kb / "index.md").is_file())
            self.assertIn(f"{custom_kb}/index.md", (home / "AGENTS.md").read_text(encoding="utf-8"))

            # Modify a copied skill and verify default run preserves it, while --force replaces it.
            target_skill = home / ".agents" / "skills" / "unslop" / "SKILL.md"
            target_skill.write_text("modified\n", encoding="utf-8")

            keep_res = run_setup(["--kb-dir", str(custom_kb)], env)
            self.assertEqual(keep_res.returncode, 0, keep_res.stderr + keep_res.stdout)
            self.assertEqual(target_skill.read_text(encoding="utf-8"), "modified\n")
            self.assertIn("kept existing", keep_res.stderr)

            force_res = run_setup(["--kb-dir", str(custom_kb), "--force"], env)
            self.assertEqual(force_res.returncode, 0, force_res.stderr + force_res.stdout)
            self.assertNotEqual(target_skill.read_text(encoding="utf-8"), "modified\n")

            chk = run_setup(["--kb-dir", str(custom_kb), "--check"], env)
            self.assertEqual(chk.returncode, 0, chk.stderr + chk.stdout)


if __name__ == "__main__":
    unittest.main()
