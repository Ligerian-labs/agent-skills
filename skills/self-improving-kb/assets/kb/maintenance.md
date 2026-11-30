<!-- Covers how KB changes are proposed, reviewed and merged; load before changing KB content, branches, commits, or PRs. -->
# Maintenance

- KB docs are instructions. Every edit is reviewed before it reaches `main`.
- Use a branch for every update, then open a pull request. Names: `kb/add-<topic>`, `kb/update-<topic>`, `kb/refactor-<what>`.
- The PR body says what changed, why, the evidence, a per-file summary, and each `[inferred, verify]` item.
- A change needs evidence: a primary source, a reproduction, or an explicit instruction from the owner.
- One lesson per PR. Prefer narrowing or deleting a rule over adding one.
- Nothing private: no credentials, no personal data, no client material.
- Merging is the owner's decision. To let agents merge reviewed changes themselves, the owner writes that authorization here, with its date and its conditions.
