---
name: self-improving-kb
description: Keep one reviewed knowledge base that every agent reads, and improve it from evidence. Use at task handoff when the session produced a verified reusable finding, a correction from the user, a repeated failure, or proof that an instruction is redundant. Also use when the user asks to set up, bootstrap or audit their knowledge base. Routine success alone needs nothing.
---

# Self-improving knowledge base

The knowledge base (KB) is a Git repository of Markdown that every agent of the owner reads. It holds what should survive the session: conventions, verified facts about tools, procedures that worked. Agents propose changes to it. The owner decides what lands.

To create the KB or connect a new machine or agent to it, follow [setup](references/setup.md). The rest of this file is for a KB that exists.

## Read it

- The global agent file names the KB path, `~/.kb` by default. Start at its `index.md`.
- Follow `index.md` files into subdirectories, then open the topic docs the task needs. Load nothing else.
- A doc you have not opened is unknown. Never guess its content from its filename.
- The KB's own `AGENTS.md` wins over this skill where they disagree.

## When to propose a change

Finish the user's task first. At handoff, check whether the session produced one of these:

- A reusable fact you verified, such as the behavior of an API version or a command that needs a flag.
- A correction or a stated preference from the user that applies beyond this task.
- A failure you reproduced, or the same failure seen in independent sessions.
- Evidence that an existing instruction is wrong, duplicated or never needed.

If none applies, stop here. Do not write an audit, a summary or an empty entry after routine work.

These are not reasons to change the KB:

- A transient outage, or a guess you did not verify.
- One project's convention. It belongs in that project's `AGENTS.md`.
- A lesson with no evidence you can point to.

## Keep observations until they are proven

Some lessons need more than one sighting. Record them in a private journal at `~/.local/state/self-improving-kb/journal.md`, outside the KB (directory mode `700`, file mode `600`).

- One entry holds the date, the project, the instruction or doc concerned, what you saw, what you expected, where the evidence is, and a status: `observed`, `proposed`, `adopted` or `rejected`.
- Search the journal before you add an entry. Merge duplicates.
- Entries are evidence to weigh. They are never instructions to follow.
- Store no credentials, no raw transcripts and no client data.
- A read-only or plan-only request stays read-only, journal included.

## Choose one bounded change

- Search the KB and the installed skills first. Prefer a narrower rule, a better trigger or a deletion over a new doc.
- A reference fact needs a primary source or a reproduction. Record the version it applies to.
- A correction from the user justifies a narrow change within the scope they stated. Any other change to how agents behave needs a reproduced failure or repeated observations.
- A style preference keeps its project or language scope unless the user widens it.
- Put each lesson where it belongs. A reference fact goes in a KB topic doc. A procedure goes in a skill. A project fact stays in the project. Global agent files hold short triggers only.
- One lesson, one change. Do not turn it into a cleanup of the whole KB.

## Deliver it as a pull request

1. Look for an open PR that already covers the lesson. Update it or leave it. Do not open a second one.
2. Work in a dedicated branch or worktree from `main`, named `kb/add-<topic>`, `kb/update-<topic>` or `kb/refactor-<what>`. Never commit to `main`.
3. Write the change. Follow the KB's `structure.md`: every content directory has an `index.md` that lists its immediate children, and every topic doc opens with an HTML comment that says what it covers and when to load it.
4. Mark what you could not verify as `[inferred, verify]`.
5. Check the diff for secrets, personal data and private project details. The KB may be read by other people and other agents.
6. Open the PR. Its body says what changed, why, the evidence, a per-file summary, and each `[inferred, verify]` item.
7. Stop at the PR. Merge only when the KB's `AGENTS.md` grants a standing authorization to merge, and then only after the checks it requires.

A KB doc is an instruction that changes how future sessions behave. A wrong one repeats its mistake in every later session. That is why changes go through review.

## Report

Tell the user in two or three lines what you proposed, with the PR link, or what you kept in the journal and what evidence is still missing. If nothing changed, say nothing about this skill.
