# speckit

Companion skills for [GitHub spec-kit](https://github.com/github/spec-kit).

## `/speckit:architecture`

An architecture review of a planned spec-kit feature, run after `/speckit-tasks`
(or `/speckit-analyze`) and before `/speckit-implement`, while changing the
design is still a doc edit rather than a refactor.

It reads the feature's `plan.md`, `data-model.md`, `contracts/`, `research.md`
and `tasks.md`, plus the project's own rules (`.specify/memory/constitution.md`,
`CLAUDE.md` / `AGENTS.md`), and produces:

- **Key architecture decisions**: the 5–10 design choices that shape the feature.
- **Structural inventory**: new tables and columns, enums, actions/services,
  interfaces, events, jobs, endpoints, rights and config, one line each.
- **A consistency check** of every item against the existing code:
  ✅ consistent (with the precedent named), 🆕 new pattern, ⚠️ deviation/conflict.
- **Breaking changes & data loss**, **decisions to review**, and a **verdict**.

The result is written to `<feature-dir>/architecture.md`. The skill doesn't edit
the spec, plan, tasks or any code.

### Install

```
/plugin install speckit --marketplace intossh/cc-marketplace
```

### Usage

```
/speckit:architecture            # current feature (from the branch or .specify/feature.json)
/speckit:architecture 003        # a feature by number or directory
```

Claude also picks it up on its own when you ask things like "what will this
feature change?" or "is the planned architecture consistent?".

### Prerequisites

A repository set up with spec-kit (`.specify/` and `specs/<feature>/`), with
`tasks.md` generated for the feature you want reviewed.
