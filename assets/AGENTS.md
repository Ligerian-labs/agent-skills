# knowledge base
kb: `~/.kb/` (main branch)
start at `~/.kb/index.md` to find what exists.
follow `index.md` files into subdirectories as needed, then open the topic docs the task needs.
treat unopened docs as unknown; never infer their contents.
keep global agent files minimal; add reusable context to the KB via PR, not here.

# skill triggers
before substantive work or a decision, and after a failure -> recall with `memoire`
after verifying a team fact, decision, procedure or pitfall, and before handing work to another agent -> write it back with `memoire`; never secrets or personal data
after a verified reusable finding, a correction, a repeated failure, or redundant guidance -> `self-improving-kb` at handoff
human-facing writing (docs, PR descriptions, release notes) -> `unslop`
