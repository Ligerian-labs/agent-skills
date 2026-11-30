#!/usr/bin/env python3
"""Check that every folder under skills/ is a loadable skill.

A skill is a folder with a SKILL.md whose front matter has a `name` equal to
the folder name and a non-empty `description`.
"""

from __future__ import annotations

import sys
from pathlib import Path

SKILLS = Path(__file__).resolve().parent.parent / "skills"


def front_matter(text: str) -> dict[str, str]:
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return {}
    fields: dict[str, str] = {}
    key = None
    for line in lines[1:]:
        if line.strip() == "---":
            return fields
        if line[:1] in (" ", "\t") and key:
            fields[key] = f"{fields[key]} {line.strip()}".strip()
        elif ":" in line:
            key, _, value = line.partition(":")
            key = key.strip()
            value = value.strip()
            fields[key] = "" if value in (">", ">-", "|", "|-") else value.strip("\"'")
    return {}


def problems_of(folder: Path) -> list[str]:
    skill_file = folder / "SKILL.md"
    if not skill_file.is_file():
        return ["has no SKILL.md"]
    fields = front_matter(skill_file.read_text(encoding="utf-8"))
    if not fields:
        return ["SKILL.md has no closed front matter block"]
    problems = []
    if fields.get("name") != folder.name:
        problems.append(f"name is {fields.get('name')!r}, expected {folder.name!r}")
    if not fields.get("description"):
        problems.append("description is empty")
    return problems


def main() -> int:
    folders = sorted(path for path in SKILLS.iterdir() if path.is_dir())
    failed = False
    for folder in folders:
        for problem in problems_of(folder):
            failed = True
            print(f"skills/{folder.name}: {problem}")
    if failed:
        return 1
    print(f"{len(folders)} skills, each with a name and a description.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
