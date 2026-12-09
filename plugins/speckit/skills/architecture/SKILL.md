---
name: architecture
description: "Distill the key architecture decisions of the current spec-kit feature (new tables and columns, enums, models, actions/services, interfaces, events, jobs, endpoints, rights, config, breaking changes) from spec.md, plan.md, data-model.md, contracts/ and tasks.md, lay out the feature's key design choices, check them and every new artifact against the existing codebase for consistency, and write a compact review to the feature's architecture.md. Run it after /speckit-tasks (or /speckit-analyze) and before /speckit-implement. Use it whenever the user wants to review, summarise or sanity-check what a spec-kit feature is about to build, asks 'what will this feature change', 'is the architecture consistent', 'show me the planned tables/classes', or is about to start implementing a planned feature."
argument-hint: "Optional: feature directory or number (e.g. 003), or focus areas"
---

# Spec-kit architecture review

The user is about to run `/speckit-implement`. Before code gets written they want to see, compactly, **what structural decisions the feature makes** and **whether those decisions fit the project as it is**, so they can either say "proceed" or ask for core changes while they are still cheap (a doc edit, not a refactor).

Without this they read tasks.md, data-model.md and the plan side by side and reconstruct the architecture in their head. Your job is to do that reconstruction for them, faithfully and briefly, and to add the one thing the documents can't tell them: how each decision compares with the code that already exists.

This is a review, not a rewrite. Don't edit spec.md, plan.md, tasks.md or any code. The only file you write is `architecture.md` in the feature directory.

## 1. Find the feature

Resolve the feature directory in this order and stop at the first that works:

1. An argument naming a directory or number (`003`, `specs/003-…`).
2. `.specify/scripts/bash/check-prerequisites.sh --json --require-tasks --include-tasks` from the repo root (gives `FEATURE_DIR` and the available docs).
3. `.specify/feature.json` → `feature_directory`.
4. The current git branch matching a `specs/<branch>` directory.
5. Otherwise ask the user which feature.

`tasks.md` should exist; if it doesn't, say the feature isn't planned far enough and suggest `/speckit-tasks`. Missing optional docs (data-model, contracts, research) are fine; work from what exists.

## 2. Read the plan, then the project's rules

Read, in this order: `plan.md`, `data-model.md`, `contracts/*`, `research.md`, `tasks.md`, and from `spec.md` only what you need to understand a decision (clarifications, key entities). Then read the project's own rules: `.specify/memory/constitution.md`, the root `CLAUDE.md`/`AGENTS.md`, and any architecture docs they point to. These tell you what "consistent" means for this project (module boundaries, naming, where actions live, migration rules, soft deletes, lists, error format…).

## 3. Extract the decisions

Pull out two different things, because the user reviews them differently:

**a) Key architecture decisions**: the handful of design choices that shape the whole feature, i.e. *how* it solves the problem. Examples: "store a snapshot of the price on the order line instead of joining the price list", "a dedicated state machine instead of boolean flags", "a separate package with no UI dependency, run in a background worker", "validate the whole batch before any write". They usually live in research.md (R1, D2…) and the plan's summary, and each has a reason and often a rejected alternative. Aim for about 5–10. This is where the user decides whether the feature's shape is right; a wrong choice here means rework everywhere.

**b) The structural inventory**: the concrete artifacts those choices produce, i.e. tables, columns, enums, classes, routes, rights, config. This is where the user checks naming, placement and fit, item by item. A decision is anything that would be expensive to change once implemented, or that sets a pattern other code will copy. Typical kinds (Laravel/PHP names in brackets; use the equivalent for other stacks):

- **Data**: new tables, new or changed columns (type, nullability, default), unique constraints and indexes that encode business rules, foreign keys and their delete behaviour, soft deletes or not, data migrations/backfills, anything dropped or deleted. [migrations, Eloquent models, casts]
- **Domain types**: enums and their values, state machines and allowed transitions, value objects. [PHP enums]
- **Behaviour units**: new actions/services/use cases and where they live, public interfaces between modules, things removed or rewritten. [Actions, Services, module contracts/interfaces]
- **Async and side effects**: events and who listens, jobs, scheduled commands, notifications and their types, mail.
- **API surface**: new, changed and removed endpoints, request/response shape changes, error codes, **breaking changes**. [routes, FormRequests, Resources]
- **Access**: new permissions/abilities, roles that get them, policies. [Gates, Policies]
- **Cross-cutting rules**: locking and concurrency, transactions, invariants the feature enforces, config and env keys, dependency direction between modules/packages.

Merge duplicates across docs (data-model, tasks and contracts often describe the same column three times). Skip anything routine for the project (a translation entry, a docs update, a test file): it isn't an architecture decision. When the documents disagree about a decision (data-model says nullable, the task says required), keep it and note the conflict, because it changes what gets built.

## 4. Check each decision against the code

This is a light check, not an audit: you're looking for precedent, collisions and drift, using searches and directory listings rather than reading whole files. Check both the key decisions (has the project solved a similar problem before, and how?) and the inventory items. For each, ask:

- **Does something like it already exist?** A table, column, enum or class with the same or a similar name or purpose (would this duplicate it, or should it reuse it?).
- **Does it follow the house pattern?** Compare with siblings: where similar classes live, how they're named, how enums are written, how migrations are named and dated, how a similar rule was solved before (e.g. "one open record per X" done before with a nullable unique column).
- **Does it cross a boundary the rules forbid?** Module A using B's internals, a dependency in the wrong direction, a constitution rule bent.

Mark each decision:

- ✅ **consistent**: follows an existing pattern; name the precedent (`path` or class) in a few words.
- 🆕 **new pattern**: no precedent in the project; worth a conscious yes, because others will copy it.
- ⚠️ **deviation / conflict**: differs from an existing pattern, collides with existing code, breaks a project rule, or the docs disagree. Say concretely what differs.

Keep the effort proportional: a quick search for each decision, a closer look only where something smells. If the feature is large, prioritise data and public interfaces, which are the hardest to change later.

## 5. Write the review

Write it to `<feature-dir>/architecture.md` (overwrite a previous one) and print the same content in your reply. Keep it tight: about 60–120 lines for a big feature, much less for a small one. One line per inventory item; the reader can open the docs for detail, so cite where each one is defined (`data-model.md`, `T007`, `R5`). Inventory lines don't repeat the reasoning already given in the key decisions table; point to it instead (`see K2`). Every inventory line carries a mark; a plain fact that isn't a decision of its own (a list of call sites, "runs in a transaction") belongs inside the line or K row it supports. The "Breaking changes & data loss" section is the exception: it lists consequences, unmarked.

Use this structure, dropping empty sections:

```markdown
# Architecture review: <feature name>

<feature dir> · reviewed <YYYY-MM-DD> · docs: plan, data-model, contracts, research, tasks

<2–3 sentences: what the feature changes structurally, in plain words.>

## Key architecture decisions

| # | Decision | Fits the project? |
|---|---|---|
| K1 | <the choice and why, in one or two sentences> (R1) | ✅ <precedent>, or 🆕 / ⚠️ <what to weigh> |
| K2 | … | … |

## Data
- 🆕 `table_name` — <purpose; key columns, uniques, FKs> — data-model · T007 — <note>
- ✅ `table.column` <type, null/default> — <purpose> — T006 — like `other_table.archived_at`

## Domain
## Behaviour & boundaries
## Async & side effects
## API & access
## Cross-cutting rules
## Breaking changes & data loss

## Decisions to review
1. <the 3–7 items that most deserve the user's judgement, from the key decisions or the inventory (cite K# or the item): ⚠️ items first, then 🆕 patterns that will spread, breaking changes, irreversible migrations; for each, why it matters and a suggested option>

**Verdict**: <"Consistent — ready for /speckit-implement" or "Review N items before implementing">
```

Write for someone who knows the project well: no explanations of what a migration or an enum is, no restating the spec's user stories, no praise. Be specific in the notes ("unique on nullable `active_session_id`, same pattern as `carts.checkout_id`" beats "follows existing patterns").

End your reply with the verdict and a short question: proceed to `/speckit-implement`, or which decisions to change first. If the user asks for changes, update the spec-kit docs as asked and re-run the review.
