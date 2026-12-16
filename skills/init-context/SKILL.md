---
description: Scaffolds the project context doc that /review and /self-review check plan alignment against. Use when the user wants to set up a context/plan doc for this plugin, or asks "how do I use the plan alignment feature". Invoked as /code-health-reviewer:init-context.
---

# /init-context

Creates the project context doc from the template and helps fill in the two
sections that matter most for plan alignment: Goal and Non-goals. Everything
else in the template is left for the user to fill in at their own pace —
this skill doesn't try to guess milestones or invariants on the user's
behalf, since those are exactly the claims a review later checks a change
against, and a fabricated one would be worse than a blank one.

## Steps

1. **Check for an existing context doc first**, using the same discovery
   order as `scripts/find-context.sh` (checked in this order: an explicit
   path if the user names one, `.code-health/context.md`, then `PLAN.md`,
   `ROADMAP.md`, `CONTEXT.md`, `ARCHITECTURE.md`, `docs/plan.md`). If one
   already exists, tell the user and ask whether they want to edit it
   instead of creating a new one — do not silently overwrite it.

2. **Ask the user** (don't assume):
   - Where to put the new file. Default suggestion: `.code-health/context.md`,
     since that's the plugin's own well-known location and won't collide
     with a repo's existing docs.
   - A few sentences for **Goal**: what this project is for.
   - A few sentences for **Non-goals**: what it deliberately will not do.
     If the user isn't sure, it's fine to leave this blank — an honest
     blank is better than a guessed one, since a non-goal is used later to
     flag conflicts.

3. **Copy `${CLAUDE_PLUGIN_ROOT}/templates/context.md`** to the chosen
   path, fill in the Goal and Non-goals sections from the user's answers,
   and leave the remaining sections (Current milestone, Architectural
   invariants, Conventions, Definition of done) as the template's
   placeholder comments, for the user to fill in later.

4. **Tell the user what happens next**: `/review` and `/self-review` will
   now find this file automatically (no `--context` flag needed, as long as
   it's at the default path), and that the more of the remaining sections
   they fill in, the more specific the plan-alignment findings can be.
