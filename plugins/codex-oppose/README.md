# codex-oppose

An adversarial second opinion from OpenAI Codex, for Claude Code.

Claude writes the code; Codex — an independent model running locally — critiques
it and offers its own alternative for discussion. The two models have different
blind spots, so together they catch problems a single agent misses. Codex only
reads and critiques; it never edits your code.

## Why

A single coding agent reviews its own work against its own assumptions. A second
model, prompted to be adversarial and kept partly out of the loop, is far more
likely to spot the flaw the first one talked itself past. This plugin makes that
second opinion a one-command (or fully automatic) step.

It is designed to drop into Claude Code **Agent Teams**: give one teammate the
"Codex opponent" role and it runs this skill after each significant change,
bringing the verdict back into the shared task list.

## Prerequisites

The **Codex CLI** must be installed and authenticated on your machine.

Arch Linux (recommended — native binary from the `extra` repo):

```bash
sudo pacman -S openai-codex ripgrep git
codex          # first run: sign in with your ChatGPT account
codex --version
```

Other systems: install via your package manager or `npm install -g @openai/codex`,
then run `codex` once to authenticate.

Notes:
- Codex authenticates with your ChatGPT account by default (token stored in
  `~/.codex/auth.json`), so no separate API key is required.
- OpenAI currently permits using a Codex subscription in third-party workflows,
  so running the opponent does not require paying API rates. Verify your plan's
  current terms.

## How Claude uses it

After install the skill is available as `/codex-oppose:codex-oppose`, but the
point is that Claude invokes it **on its own** when a non-trivial piece of work
is complete and an independent review would help — before marking a change done,
after finishing a module or feature, on security- or performance-sensitive code,
or whenever you ask for "a second opinion" or "what does Codex think".

The skill runs the bundled script, which calls `codex exec` in **read-only
sandbox** mode. Codex progress streams to stderr; the clean verdict comes back on
stdout as Markdown with these sections:

- **Verdict** — one-line summary.
- **Critical issues** — problems that must be resolved.
- **Risks and edge cases** — security, performance, concurrency, boundaries.
- **Better approach** — fixes to the proposal as written.
- **Your own solution (for discussion)** — Codex's own alternative if it would
  approach the problem differently, presented as a design option with tradeoffs,
  not a verdict.
- **What is done well** — so nothing good gets thrown away.

## Context: the important part

Codex is stateless. Each run knows nothing about your Claude conversation, the
task, or the intent. Uninformed, it critiques against assumptions it invents.
Claude is the only party that holds the context, so it passes context two
complementary ways:

- `--context "<text>"` — a short brief: what the code is meant to do, the hard
  constraints (things the opponent must not propose violating), and anything
  already tried and rejected and why.
- `--spec <file.md>` — path(s) to the feature's specification markdown so Codex
  reads the full requirements itself. This is the primary path when work is built
  on a spec (e.g. a Spec-kit feature spec). Repeatable for multiple files. Codex
  reads them in-sandbox, so even large specs cost little prompt space.

Typical Spec-kit workflow: a spec is written for a feature, work happens against
it, and when Claude asks Codex to oppose the result it names the feature and
passes the feature's spec markdown with `--spec`.

## Script reference

The script lives at `skills/codex-oppose/scripts/codex-oppose.sh`. Input modes:

| Invocation | Opposes |
|---|---|
| `codex-oppose.sh <file> [<file2> ...]` | one or more files |
| `codex-oppose.sh --diff [<git-ref>]` | a git diff (default: `HEAD`) |
| `codex-oppose.sh --staged` | staged changes |
| `codex-oppose.sh --stdin` | text piped on stdin |

Flags (before targets):

| Flag | Effect |
|---|---|
| `--context "<text>"` | intent / constraints / background (repeatable) |
| `--spec <file.md>` | spec file for Codex to read (repeatable) |
| `--focus "a,b"` | narrow the critique focus |
| `--model <model>` | override the model (default `gpt-5.4`) |
| `--effort <low\|medium\|high>` | reasoning effort (default `high`) |

Environment overrides: `CODEX_OPPOSE_MODEL`, `CODEX_OPPOSE_EFFORT`.

Example:

```bash
skills/codex-oppose/scripts/codex-oppose.sh \
  --context "Refactoring the dunning state machine. States ACTIVE/PAST_DUE/PAYMENT_REQUIRED/CANCELED are fixed by spec — do not propose changing them, only the transition logic." \
  --spec specs/subscriptions/dunning.md \
  --diff
```

The opponent runs with a different model and higher reasoning effort than Claude
on purpose, so its critique is not an echo.

## Wiring into Agent Teams

Give one teammate the opponent role, e.g. in your `CLAUDE.md` or the team brief:

> One teammate holds the "Codex opponent" role. After each completed non-trivial
> implementation it runs the codex-oppose skill over the finished changes —
> passing the feature's intent via `--context` and the feature spec via `--spec`
> — and brings the verdict back into the shared task list. Other teammates weigh
> its critique before marking a task done.

## Limits

- Codex only sees what it's passed (code/diff/stdin, plus `--context`/`--spec`,
  plus files it reads in-sandbox). It does not see the Claude conversation. If the
  critique misses the point, the usual cause is missing context that should have
  been passed.
- Even fully briefed, Codex holds less context than Claude. That gap is partly
  the point — some independence is why it catches what Claude misses.
- Codex is adversarial by design. Not every objection is valid; the reviewer's
  job is to separate signal from noise.

## Security

Read the script before enabling this plugin, especially since it executes a local
CLI. It is plain Bash, invokes `codex exec` in read-only sandbox mode, and makes
no other network calls of its own. Only install plugins from sources you trust.

## License

MIT.
