# Set up the knowledge base

Use this when the user asks to create their KB, to connect another machine or agent to it, or to audit it. It runs in four phases. Stop after phase 1 and wait for the user's approval.

## Phase 1: audit, then stop

1. Find the global agent files that exist and read them: `~/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, and the equivalent for any other agent the user runs.
2. Check whether `~/.kb/` exists, whether it is a Git repository, and whether it has a remote.
3. Read the current project's `AGENTS.md` or `CLAUDE.md` if there is one.
4. List every distinct concern you found in those files. Sort each one into a KB topic doc (reusable reference), a skill (a procedure with a trigger), or project-only context that stays where it is.
5. Show the user the plan: the KB tree you propose, the block you will add to the global agent file, and what moves out of which file. Mention anything you would delete.

Wait for approval before you write anything.

## Phase 2: create the KB

1. If `~/.kb/` does not exist, copy [assets/kb/](../assets/kb/) to `~/.kb/` and run `git init -b main` in it. Commit the template as the first commit. This is the only commit that goes straight to `main`.
2. Ask the user to create a private remote and add it. A KB with no remote has no pull requests, so it has no review.
3. Move the approved content in on a `kb/add-<topic>` branch. Follow `structure.md` from the template.
4. Open a PR for that branch and stop. The user reviews and merges it.

If `~/.kb/` already exists, keep its content and its rules. Add only what is missing.

## Phase 3: point the agents at it

1. Add the block from [assets/global-agents.md](../assets/global-agents.md) to the user's global agent file. Merge it with what is there. Never drop an existing line without saying so.
2. Keep one canonical global file. Make the other agents' files symbolic links to it, after you preserved any content only they had. For example `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md` can both link to `~/AGENTS.md`.
3. Install this skill for each agent, as described in the README of the repository it came from.

## Phase 4: verify

1. Start a fresh session in an unrelated project. Ask what the KB says about one topic you added. The agent must open `index.md`, then the topic doc, and answer from it.
2. Confirm the skill appears in that session's skill list.
3. Report what was installed and what was checked. Say plainly if a check could not run.

This setup installs no scheduler and no background job. The KB improves when a working session meets one of the triggers in the skill.
