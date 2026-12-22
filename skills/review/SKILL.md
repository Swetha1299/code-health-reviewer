---
description: Reviews a code change for code health (Google Engineering Practices style) and for alignment with the project's plan/context sources. Use when the user asks to review a change, a diff, a branch, or a pull request. Invoked as /code-health-reviewer:review [target] [--context path] [--pr number].
---

# /review

Produces a calibrated, low-noise code review plus a plan-alignment pass,
using the reviewer subagent. This skill runs in the main conversation
thread (where Bash is normal), gathers everything the agent needs, and
delegates the judgment to the read-only `reviewer` agent — never the other
way around.

## Steps

1. **Parse arguments** from the user's request:
   - An optional target: a branch name, `pr:<number>`, or nothing (staged
     changes / working tree, per `gather-change.sh`'s own fallback order).
   - An optional `--context <path>`, forwarded to `find-context.sh`.
   - An optional `--pr <number>`, forwarded to `find-context.sh` for ticket
     discovery, and usable as the gather target (`pr:<number>`) too.

2. **Gather the change.** Run:
   ```
   ${CLAUDE_PLUGIN_ROOT}/scripts/gather-change.sh [target]
   ```
   If this exits non-zero, stop and relay its stderr message to the user
   instead of guessing at a diff — it already explains the problem (not a
   git repo, no `gh`, bad ref, etc.) and how to fix it.

   If the script's size warning fires (more than 30 files changed), tell
   the user up front that the review will be design-level feedback only
   and a split is recommended, per `references/navigation-order.md` step 2.

3. **Find context sources.** Run:
   ```
   ${CLAUDE_PLUGIN_ROOT}/scripts/find-context.sh [--context <path>] [--pr <number>]
   ```
   This never fails the overall review — "nothing found" is a valid,
   expected result that the agent reports plainly.

4. **Delegate to the reviewer agent.** Invoke the `reviewer` subagent
   (`@agent-code-health-reviewer:reviewer`) with a prompt that includes,
   verbatim:
   - The full output of `gather-change.sh` (mode, file list with
     REVIEW/SKIM tags, size warning if any, and the diff).
   - The full output of `find-context.sh` (every source found, or the
     explicit "none found" line).
   - The target description (what was reviewed and how, in plain language),
     so the agent's summary can mention it.

   Do not add your own commentary, judgment, or pre-filtering to what you
   pass the agent — the point of the script-based gathering is that it's
   deterministic and auditable, not shaped by a model's guess about what
   matters.

5. **Return the agent's review verbatim** to the user. Don't summarize or
   re-word it; the output contract (`references/output-contract.md`) is
   already the final form.

## References (read by the reviewer agent, not by you)

The files below are read in full by the `reviewer` subagent itself, per
its own instructions in `agents/reviewer.md` — **you (the orchestrating
skill) should not read them.** Doing so only duplicates the exact same
reads the subagent is about to make on its own, adding several round
trips of pure latency and cost before the delegation even happens, with
no effect on the review's content. Your job in this skill is steps 1–5
above: gather, delegate, return — not to apply the rubric yourself.

They're listed here only so you can find them if you ever need to debug
or edit this skill's or the agent's behavior:
- `references/rubric.md` — the eleven categories
- `references/severity.md` — labels and verdicts
- `references/comment-style.md` — how findings should read, and the
  prompt-injection rule
- `references/navigation-order.md` — the review order
- `references/context-sources.md` — what context sources exist and their
  precedence
- `references/plan-alignment.md` — how to grade alignment
- `references/output-contract.md` — the exact output shape

These same files are shared with the `self-review` skill by path; don't
duplicate their content there.
