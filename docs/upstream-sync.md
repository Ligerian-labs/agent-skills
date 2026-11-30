# Upstream sync

Eight skills in this repository come from other repositories. This page explains how they stay current and how to change the list.

## What is pinned

[`upstream.json`](../upstream.json) is the source of truth. For each upstream repository it holds the branch to follow, the commit the skills were last copied from, and the skills taken from it:

```json
{
  "repo": "mattpocock/skills",
  "author": "Matt Pocock",
  "license": "MIT",
  "license_file": "LICENSE",
  "branch": "main",
  "commit": "95249b0b49782349740fd9b8c6ce32b4e59e497a",
  "date": "2026-10-07",
  "skills": [{ "name": "grilling", "path": "skills/productivity/grilling" }]
}
```

`name` is the folder under `skills/` here. `path` is the folder in the upstream repository.

A vendored skill is a byte-for-byte copy of the upstream folder at the pinned commit. The only addition is the upstream `LICENSE`, copied into the skill's folder when the folder has none of its own. [`UPSTREAM.md`](../UPSTREAM.md) is generated from `upstream.json`.

## The daily job

[`sync-upstream.yml`](../.github/workflows/sync-upstream.yml) runs every day at 05:17 UTC, and on demand from the Actions tab.

1. It runs `scripts/sync_upstream.py sync`. For each upstream, the script fetches the head of the followed branch, copies the skills and moves the pin.
2. It verifies the result with `sync_upstream.py check` and `check_skills.py`.
3. If nothing changed, it stops.
4. Otherwise it commits to the branch `chore/sync-upstream` and opens a pull request. If that pull request is already open, it updates it. There is never more than one.

The pull request lists the upstreams that changed, with a link to the upstream commits since the last sync. A maintainer reads the diff and merges.

The job never pushes to `main`. A skill is a set of instructions an agent follows, sometimes with permission to merge code. An upstream change must be read by a person before it ships to everyone who installed this repository.

Two things to know about GitHub:

- GitHub pauses scheduled workflows in a public repository after 60 days without activity in it. It sends an email first. Re-enable the workflow from the Actions tab.
- A pull request opened by the workflow's own token does not start other workflows, so `check` does not run on it. The sync job runs the same checks itself before it opens the pull request.

The repository setting **Settings > Actions > General > Allow GitHub Actions to create and approve pull requests** must be on.

## Run it by hand

You need `git` and Python 3.9 or newer.

```sh
scripts/sync_upstream.py sync       # copy the latest upstream skills and move the pins
scripts/sync_upstream.py check      # verify the skills against their pinned commits
scripts/sync_upstream.py restore    # copy the skills again from their pinned commits
```

`check` fails when a vendored file was edited by hand, added, removed, or lost its executable bit. `restore` undoes that.

## Add a skill from an upstream

1. Add it to the `skills` list of its upstream in `upstream.json`, or add a new upstream entry. For a new entry, set `commit` to the current head of the branch.
2. Run `scripts/sync_upstream.py restore`, then `scripts/sync_upstream.py check`.
3. Add the skill to the tables in the README, with its author.
4. Open a pull request.

Check the upstream license first. This repository only vendors skills whose license allows redistribution, and it always ships that license with the skill.

## When an upstream moves or removes a skill

The sync fails with a message that names the missing path. Nothing is deleted here. Fix the `path` in `upstream.json`, or remove the skill from the list and delete its folder in the same pull request.

## Why the skills are not edited

Local edits would be lost at the next sync, and nobody could tell what differs from the author's version. Settings go in your own `CLAUDE.md` or `AGENTS.md`. A real change to a skill goes to its author as a pull request, or into a copy under a new name.
