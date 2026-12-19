# Using the skills

How each skill is triggered, what to expect, and what it needs. The exact behavior is in each `SKILL.md`. Those files are short, read them.

## grilling

**Say:** "grill me on this plan".

The agent maps your plan as a tree of decisions and interviews you in rounds. A round holds every question that can be asked now, numbered, each with the agent's recommended answer. You answer by number: "1 yes, 2 the second option, 3 no, because...". Your answers unlock the next round.

The agent looks up facts itself, in the code or the docs. Decisions are yours, and it waits for them. The session ends when no question is left, and the agent does not act until you confirm.

Use it before anything expensive: a new feature, a migration, a refactor with more than one reasonable design.

## council

**Say:** "council", after the work is done and the checks pass.

The agent starts three reviewers on three models from three different providers, read-only, and asks each for findings and a score out of 10. It checks each finding against the code, fixes what is real, and asks for a fresh review. It stops when all three are satisfied, and it pushes back on scope creep.

Name your council members in your `CLAUDE.md` or `AGENTS.md`. If one provider cannot be reached, the skill reports it. It does not substitute a model.

## file-pr

**Say:** "file a PR".

The agent checks that no pull request exists for the branch, reads the diff against the base, and writes a title that says why the change matters. The description opens with the problem in plain words, then the solution. It opens a real pull request, not a draft, so review bots run.

## full-send

**Say:** "full send". Say it only when you mean it.

You are telling the agent that nobody is watching and that it owns the work until the merge. It finishes the change, proves it with evidence it observed itself, has it reviewed with `sol-loop`, files the PR with `file-pr`, watches CI and review bots with `babysit-pr`, and merges when the merge gate passes. Its final message gives the PR, the merge commit, the proof, and each decision it made for you.

It asks you only when it cannot continue alone: it cannot prove the change, the merge gate cannot pass, or the next step touches production, deletes data or leaves the repository. It never bypasses branch protection.

`full-stop`, the variant that stops before the merge, is in [tstack](https://github.com/t3dotgg/tstack).

## unslop

**Say:** "unslop this", or make it a standing rule in your agent file for everything written for humans.

The agent scans the text for the patterns that mark machine writing: inflated words, forced groups of three, "not just X, but Y", em dashes, bold labels that restate the line. It rewrites without them, then adds what was missing: an opinion, a specific detail, an uneven rhythm.

## self-improving-kb

**Say:** "set up my knowledge base" once, or run `./setup.sh`. After that it runs by itself at handoff.

See [the KB guide](self-improving-kb.md) and [personal setup](personal-setup.md).

## fix-skill

**Say:** "fix-skill `<skill-name>`" or pass a path to a skill folder after a session where the agent slipped or needed correction.

The agent finds the target skill's canonical `SKILL.md`, distills only the verified corrections, missed edge cases, and trigger gaps from the current session, and applies the smallest edit that stops the mistake from happening again. It respects Anthropic's skill authoring limits, refuses to overwrite vendored upstream skills, and verifies its own edit against a checklist before reporting what changed.

## memoire

**Say:** nothing when `assets/AGENTS.md` triggers are installed, or ask the agent to recall or save a verified finding with `memoire`.

Agents share one memory store of short records with evidence: facts, decisions, procedures, pitfalls and handoffs. Before starting work or making a decision, the agent queries `memoire memory graph query` or `recall`. After verifying something new, it writes it back or confirms an existing record.

Requires the [`memoire` CLI](https://github.com/Ligerian-labs/memoire) and a machine login. Never store secrets or personal data.
