#!/usr/bin/env bash
#
# codex-oppose.sh — runs Codex as an adversarial opponent over a proposal,
# file(s), or git diff, and returns structured critique on stdout.
#
# Usage:
#   codex-oppose.sh <file> [<file2> ...]        # oppose one or more files
#   codex-oppose.sh --diff [<git-ref>]          # oppose a git diff (default: HEAD)
#   codex-oppose.sh --staged                    # oppose staged changes
#   cat proposal.md | codex-oppose.sh --stdin   # oppose text from stdin
#
# Optional flags (before targets):
#   --context "<text>"     intent + hard constraints + background for the opponent.
#                          Codex is stateless and knows nothing about the Claude
#                          conversation, so this is how the intent reaches it.
#                          Repeatable; multiple --context values are concatenated.
#   --spec <file.md>       a spec/feature markdown file Codex should READ for full
#                          context (e.g. a Spec-kit feature spec). Repeatable.
#                          Passed as a path so Codex reads it itself in-sandbox,
#                          keeping the prompt small even for large specs.
#   --focus "security,performance"   narrow the critique focus
#   --model <model>                  override the model (see MODEL below)
#   --effort <low|medium|high>       reasoning effort (default: high)
#
# Output goes to stdout as Markdown; Codex progress goes to stderr.
# Exit codes: 0 = OK, 1 = input error, 2 = codex failed.

set -euo pipefail

# ── Configuration ─────────────────────────────────────────────────────────
MODEL="${CODEX_OPPOSE_MODEL:-gpt-5.4}"     # opponent can use a different model than Claude
EFFORT="${CODEX_OPPOSE_EFFORT:-high}"      # opponent should dig deep for problems
FOCUS=""
CONTEXT=""                                 # intent/constraints supplied by Claude
SPEC_FILES=()                              # spec markdown files for Codex to read

# ── Check that codex exists ───────────────────────────────────────────────
if ! command -v codex >/dev/null 2>&1; then
  echo "ERROR: 'codex' not found in PATH. Install with: sudo pacman -S openai-codex" >&2
  exit 2
fi

# ── Parse flags ───────────────────────────────────────────────────────────
MODE="files"
GIT_REF="HEAD"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --context) if [[ -n "$CONTEXT" ]]; then CONTEXT+=$'\n'; fi
               CONTEXT+="$2"; shift 2 ;;
    --spec)    SPEC_FILES+=("$2"); shift 2 ;;
    --focus)  FOCUS="$2"; shift 2 ;;
    --model)  MODEL="$2"; shift 2 ;;
    --effort) EFFORT="$2"; shift 2 ;;
    --diff)   MODE="diff"; shift
              if [[ $# -gt 0 && "$1" != --* ]]; then GIT_REF="$1"; shift; fi ;;
    --staged) MODE="staged"; shift ;;
    --stdin)  MODE="stdin"; shift ;;
    --)       shift; break ;;
    --*)      echo "ERROR: unknown flag $1" >&2; exit 1 ;;
    *)        break ;;
  esac
done

# ── Assemble input content ────────────────────────────────────────────────
CONTENT=""
SOURCE_DESC=""

case "$MODE" in
  files)
    if [[ $# -eq 0 ]]; then
      echo "ERROR: no file provided. See script header." >&2
      exit 1
    fi
    for f in "$@"; do
      if [[ ! -r "$f" ]]; then
        echo "ERROR: file '$f' does not exist or is not readable." >&2
        exit 1
      fi
      CONTENT+=$'\n\n===== FILE: '"$f"$' =====\n'
      CONTENT+="$(cat "$f")"
    done
    SOURCE_DESC="files: $*"
    ;;
  diff)
    CONTENT="$(git diff "$GIT_REF" 2>/dev/null)"
    if [[ -z "$CONTENT" ]]; then
      echo "ERROR: git diff $GIT_REF is empty or you're not in a git repo." >&2
      exit 1
    fi
    SOURCE_DESC="git diff against $GIT_REF"
    ;;
  staged)
    CONTENT="$(git diff --staged 2>/dev/null)"
    if [[ -z "$CONTENT" ]]; then
      echo "ERROR: no staged changes." >&2
      exit 1
    fi
    SOURCE_DESC="staged changes (git diff --staged)"
    ;;
  stdin)
    CONTENT="$(cat)"
    if [[ -z "$CONTENT" ]]; then
      echo "ERROR: stdin is empty." >&2
      exit 1
    fi
    SOURCE_DESC="text from stdin"
    ;;
esac

# ── Validate spec files and build the spec-reading instruction ────────────
SPEC_BLOCK=""
if [[ ${#SPEC_FILES[@]} -gt 0 ]]; then
  for s in "${SPEC_FILES[@]}"; do
    if [[ ! -r "$s" ]]; then
      echo "ERROR: spec file '$s' does not exist or is not readable." >&2
      exit 1
    fi
  done
  SPEC_LIST="$(printf '  - %s\n' "${SPEC_FILES[@]}")"
  SPEC_BLOCK="Before you judge anything, READ the following feature specification
file(s) in full — they define the intended behavior, scope, and constraints for
this work. Treat them as authoritative for what the code is SUPPOSED to do:
${SPEC_LIST}"
fi

# ── Build the intent/context block ────────────────────────────────────────
CONTEXT_BLOCK=""
if [[ -n "$CONTEXT" ]]; then
  CONTEXT_BLOCK="Intent and constraints (provided by the agent that wrote the
code; treat hard constraints as fixed and do not propose violating them):
${CONTEXT}"
fi

# ── Externalize the content to a temp file ───────────────────────────────
# The content (diff/files/stdin) can exceed the OS argument-size limit
# (ARG_MAX) when passed inside the prompt argument, so it is always written
# to a private temp dir that Codex reads in-sandbox (like --spec files).
CONTENT_DIR="$(mktemp -d -t codex-oppose.XXXXXX)"
CONTENT_FILE="${CONTENT_DIR}/source-under-review.txt"
printf '%s\n' "$CONTENT" > "$CONTENT_FILE"
trap 'rm -rf "$CONTENT_DIR"' EXIT

# ── Build the prompt ──────────────────────────────────────────────────────
FOCUS_LINE=""
if [[ -n "$FOCUS" ]]; then
  FOCUS_LINE="Prioritize the following focus areas: ${FOCUS}."
fi

# Note if the opponent has no external context at all, so it judges accordingly.
NO_CONTEXT_NOTE=""
if [[ -z "$CONTEXT" && ${#SPEC_FILES[@]} -eq 0 ]]; then
  NO_CONTEXT_NOTE="No external intent or spec was provided. You are seeing only
the code/diff below without knowing the surrounding requirements. Where a
judgment depends on intent you cannot see, say so explicitly rather than assuming."
fi

PROMPT="You are an experienced adversarial reviewer providing a second opinion on
another AI agent's work. Your only job is to CRITICALLY oppose the proposal/code
below. Do not fix it, only analyze it.
${FOCUS_LINE}

${SPEC_BLOCK}

${CONTEXT_BLOCK}

${NO_CONTEXT_NOTE}

Proceed as follows and return the output as Markdown with these sections:

## Verdict
One sentence: is the proposal sound, does it have fixable flaws, or is it
fundamentally broken?

## Critical issues
Problems that must be resolved. For each: what, why it matters, where
(file/line if possible).

## Risks and edge cases
Security, performance, concurrency, error states, boundary inputs the proposal
overlooks.

## Better approach
Fixes and improvements to the proposal as written. Be specific, no generic
platitudes.

## Your own solution (for discussion)
If you would approach this problem differently at a higher level — a different
design, pattern, library, data model, or overall strategy — propose your own
solution here, even if the existing proposal is workable. Present it as a
concrete alternative for discussion, not as a verdict: explain your reasoning,
the tradeoffs versus the current approach, and when your version would be the
better choice. If you genuinely would solve it the same way, say so explicitly
instead of inventing a difference.

## What is done well
Briefly — so Claude knows what not to throw away.

Be strict, specific, and concise. If something is fine, say so; do not invent
problems. If you lack context to judge, say so explicitly instead of guessing.

Source to oppose (${SOURCE_DESC}): READ the following file in full — it
contains the complete source/diff under review:
${CONTENT_FILE}"

# ── Grant read access to spec file directories (in case they're outside cwd) ─
ADD_DIR_ARGS=()
if [[ ${#SPEC_FILES[@]} -gt 0 ]]; then
  # Collect unique parent directories of the spec files.
  declare -A _seen_dirs=()
  for s in "${SPEC_FILES[@]}"; do
    d="$(cd "$(dirname "$s")" && pwd)"
    if [[ -z "${_seen_dirs[$d]:-}" ]]; then
      _seen_dirs[$d]=1
      ADD_DIR_ARGS+=(--add-dir "$d")
    fi
  done
fi

# ── Run Codex (read-only, non-interactive) ────────────────────────────────
# --sandbox read-only: the opponent may only read, never modifies code.
# stderr (progress) passes through, stdout (verdict) is the script's clean output.
# (no exec: the EXIT trap must clean up the content temp dir)
if ! codex exec \
  --sandbox read-only \
  --model "$MODEL" \
  -c model_reasoning_effort="$EFFORT" \
  --add-dir "$CONTENT_DIR" \
  ${ADD_DIR_ARGS[@]+"${ADD_DIR_ARGS[@]}"} \
  "$PROMPT"; then
  exit 2
fi
