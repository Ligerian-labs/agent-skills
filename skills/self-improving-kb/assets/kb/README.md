# Agents KB

A reviewed knowledge base for coding agents.

## Purpose

This repository holds the context your agents reuse across projects, outside any project's instruction file. Agents find it through `index.md` and load only the docs a task needs.

## Safety model

KB docs are instructions. A bad edit changes how agents behave in every later session, so changes are reviewed before they land on `main`.

- Changes arrive on `kb/add-*`, `kb/update-*` or `kb/refactor-*` branches, through a pull request.
- Uncertain claims are marked `[inferred, verify]`.
- Nothing private goes in: no credentials, no personal data, no client material.

## Rules

See [structure](structure.md) for the layout and [maintenance](maintenance.md) for how changes land.
