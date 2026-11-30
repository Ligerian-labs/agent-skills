# The self-improving knowledge base

`self-improving-kb` is the one skill in this repository that Ligerian Labs wrote. This page explains the idea. The agent's own instructions are in [the skill](../skills/self-improving-kb/SKILL.md).

## The problem

An agent starts every session knowing nothing about how you work. So you repeat yourself: use this package manager, never commit to `main`, that API changed in version 4. Most people answer by growing their `CLAUDE.md` or `AGENTS.md`. The file gets long, every session pays for all of it, and nobody remembers why half the lines are there.

## The idea

Move what you know into a knowledge base, and let the agents maintain it under your review.

- **One repository.** The KB is a Git repository of Markdown, `~/.kb` by default. Every agent you run reads the same one.
- **An index at every level.** Each directory has an `index.md` that lists its children in one line each. An agent starts at the root index, follows it to the doc it needs, and loads only that. Your global agent file shrinks to a pointer and a few triggers.
- **Changes come from evidence.** At the end of a task, the agent checks whether the session taught something reusable: a fact it verified, a correction you gave, a failure it reproduced, an instruction that turned out useless. Routine work produces nothing.
- **Every change is a pull request.** The agent works on a `kb/*` branch and stops at the PR. You read it and merge it. A KB doc changes how every later session behaves, so nothing lands unreviewed.

After a few weeks the KB holds your conventions in the words that worked, and each correction you make is one you make once.

## Set it up

Install the skill, then tell your agent:

```
Set up my knowledge base with the self-improving-kb skill.
```

It audits your current agent files, shows you a plan, and waits for your approval. Then it creates the KB from [the template](../skills/self-improving-kb/assets/kb), moves your reusable instructions in through a first pull request, and adds [a short block](../skills/self-improving-kb/assets/global-agents.md) to your global agent file.

You need a private remote for the KB, on GitHub or elsewhere. Without a remote there are no pull requests, and the review is the whole point.

## What it does not do

- It installs no background job. The KB improves when a working session meets a trigger.
- It does not merge. Merging is yours, unless you write a standing authorization in the KB's own `maintenance.md`.
- It does not store private material. Credentials, personal data and client content stay out, and the skill checks the diff for them before the PR.

## Going further

Once the loop runs, the usual next steps are a second reviewer on KB pull requests (the `council` skill does this well), and a standing authorization that lets agents merge a KB change after that review.
