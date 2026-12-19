---
name: fix-skill
description: Updates an existing agent skill with verified learnings, corrections, and edge cases from the current session. Use when the user asks to fix, patch, or improve a named skill or path after an agent slipped, missed a rule, or received feedback.
---

# Fix a skill from session learnings

When an agent makes a mistake while using a skill, fix the skill itself so the same failure does not happen again in future sessions.

## 1. Locate and read the target skill

Accept a skill name such as `review-hook` or a direct path to a skill folder or `SKILL.md`.

1. If the user gave a path, open it directly.
2. Otherwise search in this order:
   - Project folders: `.claude/skills/<name>`, `.agents/skills/<name>`, `skills/<name>`
   - User folders: `~/.claude/skills/<name>`, `~/.codex/skills/<name>`, `~/.agents/skills/<name>`
3. Follow symlinks to the canonical source directory before editing.
4. If no matching skill exists, stop and list the paths you checked.
5. If the skill is a vendored upstream copy, for example listed in an `upstream.json` manifest or marked do-not-edit, stop and warn the user instead of editing it in place.
6. Read the entire `SKILL.md` and list all sibling files or scripts in the skill folder before planning any change.

## 2. Extract verified learnings from this session

Review the conversation and isolate concrete findings that apply to future runs of the target skill:

- User corrections and explicit preferences
- Mistakes, bad outputs, or false assumptions observed during execution
- Edge cases the skill failed to cover
- Missing checks that let a bad output slip through
- Trigger issues where the skill failed to activate or activated at the wrong time
- Stale, wrong, or redundant instructions already in `SKILL.md`

Leave out one-off task context, temporary paths, secrets, credentials, personal data, and unverified guesses.

If this session produced no reusable learning for the target skill, say so and stop without editing the file.

## 3. Plan the smallest effective edit

Prefer improving what is already there over adding new sections:

- Tighten an existing rule or replace vague wording with a concrete check.
- Add a short bad-versus-good example when phrasing alone failed to steer the agent.
- Move deterministic checks such as word counts, schema validation, or formatting checks into a small script in `scripts/` instead of prose when appropriate.
- Remove or merge instructions that contradicted reality or proved redundant.

Follow the skill authoring limits:

- `name` in YAML frontmatter matches the folder name and stays at 64 characters or fewer.
- `description` stays at 1,024 characters or fewer, written in the third person, stating both what the skill does and when to use it.
- Keep `SKILL.md` focused and under 500 lines. Put long tables, templates, or reference examples in sibling files one level deep such as `references/` and link to them from `SKILL.md`.
- Write only what the agent would get wrong without the skill. Cut generic advice the model already knows.

## 4. Apply and report

1. Edit `SKILL.md` and any affected sibling files in the target skill folder.
2. Do not commit, push, or open a pull request unless the user asked for it.
3. Report:
   - The canonical path edited
   - Each learning captured and what failed before
   - What changed in `SKILL.md` or sibling files
   - Anything left out as session-specific or unverified

## 5. Verification checklist

Confirm every item before finishing:

- [ ] Edited the canonical target skill, not a dead copy or a vendored upstream skill.
- [ ] YAML frontmatter is valid, with `name` matching the folder name and <= 64 characters, and `description` in third person and <= 1,024 characters.
- [ ] `SKILL.md` stays under 500 lines and every relative link points to an existing file at most one level deep.
- [ ] Every added or modified line traces directly to a verified correction, failure, or learning from this session.
- [ ] No secrets, credentials, personal data, or one-off task clutter were written into the skill.
- [ ] At least one concrete rule, example, or checklist item now blocks the failure observed in this session from silently recurring.
