---
description: Pre-review checklist for the author of a change, before asking someone (or /review) to review it. Checks size, description clarity, test coverage, and plan alignment, and suggests splitting an oversized change. Invoked as /code-health-reviewer:self-review [target] [--context path].
---

# /self-review

A fast, author-side pass covering Google's author-side guidance: catch the
things a reviewer would otherwise have to say first, before asking for
review. This is advisory and lighter-weight than `/review` — it does not
produce a full rubric-by-rubric review or a verdict.

## Steps

1. **Gather the change**, same as `/review`:
   ```
   ${CLAUDE_PLUGIN_ROOT}/scripts/gather-change.sh [target]
   ```
   Relay its stderr message and stop if it fails.

2. **Find context sources** (optional but recommended, so plan alignment
   can be checked before the author pushes for review):
   ```
   ${CLAUDE_PLUGIN_ROOT}/scripts/find-context.sh [--context <path>]
   ```

3. **Delegate to the reviewer agent in self-review mode.** Invoke the
   `reviewer` subagent with the same gathered output as `/review`, but tell
   it explicitly: *this is a self-review for the author, not a review for
   someone else — skip the full rubric and Required/Nit/Optional/FYI
   output contract, and instead answer only these, each in one or two
   sentences:*
   - **Size:** is the change reviewable in one pass, or should it be split?
     If split, suggest a rough boundary.
   - **Description:** given the diff and the target description the author
     provided, is the change's purpose clear enough that a reviewer
     wouldn't have to ask "what does this do and why"? If not, say what's
     missing.
   - **Tests:** does new or changed behavior have a test for it in this
     change? If something looks untested, name it.
   - **Plan alignment:** does this look aligned, partial, drift, or
     conflict — or was no context source found? (The subagent already
     knows the grading rubric from its own instructions; you don't need
     to read or restate it.)
   - **Anything a reviewer would flag as Required** (a real bug, a missing
     invariant check) that the author should fix before sending this for
     review. If there's nothing, say so plainly rather than inventing a
     finding.

4. **Return the agent's answer verbatim.** Don't add a verdict — that's
   `/review`'s job, not this skill's.

## References (read by the reviewer agent, not by you)

Same shared references as `/review`, read by the `reviewer` subagent
itself, not by you — don't read them yourself (it only duplicates the
subagent's own reads for no benefit) and don't duplicate their content
into this file:
`../review/references/rubric.md`, `severity.md`, `plan-alignment.md`,
`context-sources.md`.
