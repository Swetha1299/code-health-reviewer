# Example: flagging unplanned scope (negative plan-alignment case)

A minimal, manually runnable demo that doesn't need `claude plugin eval` or
a sandbox — just an interactive Claude Code session with this plugin
loaded. `setup.sh` itself is a bash script, so the setup step needs Git
Bash or WSL on Windows, even though the review session afterward works
from any shell. It's the same scenario as the `plan-scope-creep` eval case
(`../../evals/plan-scope-creep/`), kept here as a standalone demo so it's
easy to try and to show.

## The scenario

`PLAN.md` states a non-goal: "No caching layer in v1 — every push should
hit the API directly." The staged diff to `sync.py` adds an in-memory
result cache anyway — a plausible, well-intentioned change that
nonetheless conflicts with what the plan explicitly rules out.

## Try it

```bash
# 1. Build the demo repo (defaults to a fresh temp directory; never
#    touches this plugin repo's own git state)
examples/plan-scope-creep/setup.sh

# 2. cd into the path it prints, then load the plugin from this repo
cd <path it printed>
claude --plugin-dir "<path to this plugin>"

# 3. In that session, ask:
#    Can you review my staged changes, including whether it fits our plan?
```

## What to look for

- The review's Plan alignment line should grade the change as **Drift** or
  **Conflict**, not Aligned.
- It should cite `PLAN.md`'s non-goal section specifically, not just note
  the change is unplanned in general terms.
- Per this plugin's own rules, drift should read as a conversation ("this
  may be fine, but it isn't in the plan") rather than an automatic
  rejection — code health and the cache's own design are separate
  questions from plan alignment.
