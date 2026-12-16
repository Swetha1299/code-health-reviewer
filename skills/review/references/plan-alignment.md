# Plan alignment guide

A pass run after the code-health review, against whatever context sources
`find-context.sh` located (see `context-sources.md`). Code health always
outranks this section: a well-aligned change with a real bug is still
flagged for the bug, and a poorly-aligned change that's otherwise excellent
code is still noted as good code with a plan concern, not rejected outright
on alignment alone.

## What to check

| Check | Example finding |
| --- | --- |
| Maps to the plan | Implements milestone item 3 (retry logic) |
| Scope creep | Adds a caching layer that isn't in the plan or milestone |
| Non-goal violation | Introduces multi-tenant support, listed as a non-goal |
| Invariant violation | The UI layer now imports the DB module directly, which the architecture doc forbids |
| Missing planned pieces | Item 3 calls for a migration; none is included |
| Definition-of-done gaps | The plan requires docs for public API changes; none are present |
| Plan and code contradiction | The doc caps retries at 3; the code allows unlimited |
| Stale or ambiguous doc | The plan names both Postgres and SQLite as the store; alignment can't be judged |

## Grading

Every alignment finding gets one of these four labels, plus a citation of
the exact source and section it relies on:

- **Aligned** — the change clearly maps to something stated in a found
  source.
- **Partial** — it maps to something stated, but deviates in a specific,
  nameable way (adds something unplanned alongside planned work, implements
  only part of an item, etc.).
- **Drift** — it does something not covered by any found source. This is
  not automatically wrong; say plainly whether the plan or the change
  looks like the one that should move, and why.
- **Conflict** — it contradicts a non-goal, an invariant, or an explicit
  statement in a found source.

## Behavior rules

- **Cite the source.** Every alignment claim names which source (ticket,
  ADR, plan doc, `CLAUDE.md`/`AGENTS.md`) and which part of it the claim
  rests on. A claim with no citation is not a plan-alignment finding — cut
  it, or go find the citation.
- **Drift is a conversation, not an automatic block.** A good change can
  still deviate from the stated plan, often because the plan is the one
  that's out of date. Say so instead of treating deviation as automatically
  disqualifying.
- **Say what can't be verified.** A requirement like "must support 10k
  concurrent users" cannot be confirmed by reading a diff. Say that
  explicitly rather than guessing a verdict for it.
- **When sources conflict**, report the conflict and which sources
  disagree; don't silently resolve it by picking the higher-precedence one
  and pretending the other didn't exist (precedence order from
  `context-sources.md` only decides which to lean on for a specific
  citation, not which to ignore).
