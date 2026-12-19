# Agent skills

The six skills [Ligerian Labs](https://ligerianlabs.fr) installs on every coding agent, in one repository that follows their authors' updates.

Five of them were written by other people. They are copied here without changes, with their licenses, and a daily job proposes each upstream update as a pull request. The sixth is ours.

They work in Claude Code and Codex, and in any agent that reads `SKILL.md` folders.

## The six skills

| Skill | You say | What the agent does | Author |
| --- | --- | --- | --- |
| [`self-improving-kb`](skills/self-improving-kb) | "set up my KB", or nothing: it runs at handoff | Keeps one knowledge base for all your agents. When a session teaches something reusable, it proposes the change as a pull request you review. | Ligerian Labs |
| [`grilling`](skills/grilling) | "grill me" | Interviews you about a plan, round by round, until nothing is left assumed. Each question comes with a recommended answer. | [Matt Pocock](https://github.com/mattpocock/skills) |
| [`council`](skills/council) | "council" | Gets a review from three models of three different providers, each with a score out of 10. Fixes, then asks again until all three are satisfied. | [Theo Browne](https://github.com/t3dotgg/tstack) |
| [`file-pr`](skills/file-pr) | "file a PR" | Files a short pull request that opens with the problem, not with a list of changed files. | [Theo Browne](https://github.com/t3dotgg/tstack) |
| [`full-send`](skills/full-send) | "full send" | Takes a change to a merged pull request while you are away: proves it, has it reviewed, files it, watches CI and review bots, merges. | [Theo Browne](https://github.com/t3dotgg/tstack) |
| [`unslop`](skills/unslop) | "unslop this" | Removes the patterns that make a text read as machine-written, then puts a voice back in. | [Lauren Tan](https://github.com/poteto/noodle) |

`full-send` calls three other tstack skills, so they are vendored too:

| Skill | Used by | What it does |
| --- | --- | --- |
| [`sol-loop`](skills/sol-loop) | `full-send` | Has GPT Sol review a change in a loop until both agents agree. |
| [`babysit-pr`](skills/babysit-pr) | `full-send` | Watches a pull request through CI and review bots and fixes the real findings. |
| [`leaving-pr-comments`](skills/leaving-pr-comments) | `file-pr`, `babysit-pr` | Formats the comments an agent posts in your name. |

## Bonus skills

Extra skills written by Ligerian Labs, shipped in the same repository:

| Skill | You say | What the agent does | Author |
| --- | --- | --- | --- |
| [`fix-skill`](skills/fix-skill) | "fix-skill `<name>`" | Updates the target skill with verified corrections, edge cases, and checklist checks from the current session instead of only fixing the chat. | Ligerian Labs |

## Install

Clone the repository and run the installer:

```sh
git clone https://github.com/Ligerian-labs/agent-skills
cd agent-skills
./install.sh                        # Claude Code: ~/.claude/skills
./install.sh --to ~/.codex/skills   # Codex
```

Options:

```sh
./install.sh --link             # link instead of copy: `git pull` then updates the skills
./install.sh grilling unslop    # only some skills
./install.sh --force            # replace a skill that is already installed
```

The installer never overwrites a skill you already have unless you pass `--force`.

Start a new agent session after installing. A running session keeps the list of skills it started with.

## Requirements

- `git`, and an authenticated [GitHub CLI](https://cli.github.com) (`gh`) for `file-pr`, `babysit-pr` and `full-send`.
- `python3` for the `pr-wait` script of `babysit-pr`.
- `council` needs models from three providers, and `sol-loop` needs GPT Sol. Your agent must be able to start subagents on those models. If it cannot, the skills say so and stop. They do not swap in another model.
- `self-improving-kb` needs a Git repository for the knowledge base, with a remote, so that changes go through pull requests. The skill creates it with you: see [the KB guide](docs/self-improving-kb.md).

## How they fit together

One task, from the first prompt to the merge:

1. `grilling` before any code, so you and the agent agree on what is being built.
2. The agent works. It reads the knowledge base as it goes.
3. `council` reviews the result with three models.
4. `file-pr` files it, or `full-send` takes it all the way to the merge while you do something else.
5. `unslop` on everything the agent wrote for humans: the PR description, the docs, the release note.
6. At handoff, `self-improving-kb` proposes what the next session should know.

[Using the skills](docs/using-the-skills.md) goes through each one with examples.

## Staying up to date

`upstream.json` pins each upstream repository to a commit. Every day, the [`sync upstream`](.github/workflows/sync-upstream.yml) workflow copies the latest version of each vendored skill. When something changed, it opens one pull request with links to the upstream commits. A maintainer reads the diff and merges.

The update is a pull request on purpose. A skill is a set of instructions your agent follows, so an upstream change should be read before it reaches your machine.

To update your installation:

```sh
git pull
./install.sh --force    # not needed if you installed with --link
```

[Upstream sync](docs/upstream-sync.md) explains the workflow, how to run it by hand, and how to add a skill.

## Make them yours

Do not edit the vendored skills: the next sync would undo it, and the `check` workflow rejects it. Put your own settings in your `CLAUDE.md` or `AGENTS.md`, for example the three models that sit on your council. The skills read them from there.

If you want to change a skill itself, fork its author's repository or copy the skill under a new name.

## The guide

This repository goes with a free guide from Ligerian Labs: the six skills in practice, and the five sentences we use to brief an agent so that it works until the task is done. It is in French: [get it here](https://ligerianlabs.fr/freemium/guide-skills-prompt/).

## Credits

The work here belongs mostly to three people. Go and star their repositories.

- **Theo Browne**, [t3dotgg/tstack](https://github.com/t3dotgg/tstack): `council`, `full-send`, `file-pr`, `sol-loop`, `babysit-pr`, `leaving-pr-comments`. MIT.
- **Matt Pocock**, [mattpocock/skills](https://github.com/mattpocock/skills): `grilling`. MIT.
- **Lauren Tan**, [poteto/noodle](https://github.com/poteto/noodle): `unslop`. MIT.

[UPSTREAM.md](UPSTREAM.md) lists the exact commit each skill was copied from. Each vendored folder holds its author's license.

## License

[MIT](LICENSE) for what Ligerian Labs wrote: `self-improving-kb`, `fix-skill`, the scripts, the workflows and the docs. The vendored skills keep their authors' MIT licenses.
