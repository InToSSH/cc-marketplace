---
name: codex-oppose
description: >
  Gets an adversarial second opinion from OpenAI Codex on a proposal,
  implementation, or git diff. Runs the local Codex CLI as an independent
  opponent that only reads code (never modifies it) and returns structured
  critique: critical issues, risks, edge cases, and a better approach. Use this
  skill WHENEVER a non-trivial proposal or implementation is complete and an
  independent critical review would help — typically before marking a change as
  done, after finishing a module or feature, for security- or performance-
  sensitive code, or when the user explicitly asks for an opponent, a second
  opinion, "what does Codex think", or an adversarial review.
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/skills/codex-oppose/scripts/codex-oppose.sh:*)
---

## Purpose

Codex acts as an independent opponent to Claude's work. The goal is not consensus
but surfacing weaknesses a single agent would miss. Codex only reads and
critiques — it does not fix. Deciding what to do with the critique stays with
Claude and the user.

## Context: Codex does NOT share this conversation

This is the single most important thing to get right. Each run of Codex is
stateless: it knows nothing about this conversation, the task, the intent, or any
decisions already made. Left uninformed, it will critique against assumptions it
invents, and its objections will miss the point. You (Claude) are the only party
that holds the context, so you must pass it. There are two complementary ways,
and you should usually use both:

1. `--context "<text>"` — a short brief in your own words: what the code is
   meant to do, the hard constraints (things the opponent must NOT propose
   violating), and anything already tried and rejected and why. Always fill this
   in; you are the only one who knows it.

2. `--spec <file.md>` — point Codex at the feature's spec markdown file(s) so it
   reads the full requirements itself. This is the primary path when the work is
   built on a spec. In the typical workflow a Spec-kit specification is written
   for a feature and the work happens against it — so whenever you are working on
   a spec'd feature, tell Codex which feature it is and pass the feature's spec
   markdown file(s) with `--spec`. Codex reads them in-sandbox, so even large
   specs cost little prompt space. You can pass `--spec` more than once for
   multiple files (e.g. spec + design notes + data model).

Prefer `--spec` for the authoritative requirements and `--context` for the
short "here's what I just did and why" brief. If you provide neither, Codex is
told it has no external context and to flag any judgment that depends on intent
it cannot see — usable, but weaker. Do not leave Codex uninformed when a spec or
intent exists.

## When to run this skill

Run after finishing non-trivial work, especially:
- a completed implementation of a module, class, endpoint, or migration
- an architecture or data-model proposal before implementation
- security-sensitive code (auth, payments, tokenization, PII handling)
- performance-sensitive code (SQL queries, indexers, cron, queues)
- whenever the user says "oppose this", "second opinion", "what does Codex think",
  "Codex review"

Do not run it for trivial changes (typos, formatting, one-line edits) — the
overhead of the review is not worth it.

## How to run this skill

The script ships with this plugin. Invoke it via the ${CLAUDE_PLUGIN_ROOT}
environment variable so the path resolves wherever the plugin is installed.
Choose the input mode based on the situation, and — per the context section
above — almost always attach `--context` and, when a spec exists, `--spec`.

Recommended default when working on a spec'd feature (pass the intent AND the
spec, then the changes to oppose):
```bash
${CLAUDE_PLUGIN_ROOT}/skills/codex-oppose/scripts/codex-oppose.sh \
  --context "Implementing the X part of feature Y. Constraint: <hard limits>. Already rejected: <what and why>." \
  --spec specs/feature-y/spec.md \
  --diff
```

Oppose specific files, with intent:
```bash
${CLAUDE_PLUGIN_ROOT}/skills/codex-oppose/scripts/codex-oppose.sh --context "<what this code does and why>" \
  path/to/Model.php path/to/Service.php
```

Oppose the current uncommitted changes (most common case after finishing work):
```bash
${CLAUDE_PLUGIN_ROOT}/skills/codex-oppose/scripts/codex-oppose.sh --context "<intent>" --spec specs/feature-y/spec.md --diff
```

Bare form (only when no spec or meaningful intent exists — weaker, Codex judges
blind):
```bash
${CLAUDE_PLUGIN_ROOT}/skills/codex-oppose/scripts/codex-oppose.sh --diff
```

Oppose only the staged changes:
```bash
${CLAUDE_PLUGIN_ROOT}/skills/codex-oppose/scripts/codex-oppose.sh --staged
```

Oppose a proposal/text that is not yet in a file (e.g. a plan just generated):
```bash
${CLAUDE_PLUGIN_ROOT}/skills/codex-oppose/scripts/codex-oppose.sh --stdin <<'EOF'
<paste the proposal or plan to oppose here>
EOF
```

Narrow the focus when there is a specific concern:
```bash
${CLAUDE_PLUGIN_ROOT}/skills/codex-oppose/scripts/codex-oppose.sh --focus "security,SQL injection,race conditions" --diff
```

## What to do with the output

1. Read Codex's full verdict.
2. Take "Critical issues" seriously — verify each against the actual code and the
   intent you passed, because the opponent may still be wrong. If an objection
   stems from context you failed to pass, that is a signal to re-run with better
   `--context`/`--spec`, not to dismiss it. Fix confirmed issues.
3. Go through "Risks and edge cases" and decide which are relevant to this case.
4. Consider "Better approach", but do not adopt it blindly — it is a suggestion,
   not an order.
5. Read "Your own solution (for discussion)" as a genuine alternative from a
   second engineer. Compare it against the current approach on its merits and the
   tradeoffs Codex names. Surface it to the user as a real design option worth
   weighing, not as noise — but do not switch to it silently or automatically.
6. Summarize for the user what Codex agreed with, what it found, its alternative
   proposal if any, and how you are responding. Do not suppress critique just
   because it targets your own work.

## Limits

- Codex only sees what you pass it: the code/diff/stdin, plus whatever you supply
  via `--context` and `--spec`, plus files it reads itself in-sandbox. It does not
  see this conversation. If its critique misses the point, the usual cause is
  missing context you should have passed — not a flaw in Codex.
- Even fully briefed, Codex will never hold as much context as Claude does. That
  gap is partly the point: some independence is why it catches things Claude
  misses. The aim is to give it enough — intent, hard constraints, the spec — that
  its critique lands on the real problem, not to make it a clone of Claude.
- When the script returns an error (missing `codex`, empty diff, unreadable file
  or spec), read the message from stderr and act on it — typically install Codex
  or fix the path.
- Codex is adversarial by design. Not every objection is valid; your job is to
  separate signal from noise, not to capitulate.
