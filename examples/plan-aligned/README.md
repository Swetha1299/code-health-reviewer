# Example: mapping to a plan item (positive plan-alignment case)

A minimal, manually runnable demo that doesn't need `claude plugin eval` or
a sandbox — just an interactive Claude Code session with this plugin
loaded. `setup.sh` itself is a bash script, so the setup step needs Git
Bash or WSL on Windows, even though the review session afterward works
from any shell. It's the same scenario as the `plan-aligned` eval case
(`../../evals/plan-aligned/`), kept here as a standalone demo so it's easy
to try and to show, and as a positive contrast to `../plan-scope-creep/`.

## The scenario

`PLAN.md`'s current milestone names "Item 3: retry logic for the sync job,
with a maximum of 3 retries and exponential backoff." The staged diff to
`sync.py` implements exactly that.

## Try it

```bash
# 1. Build the demo repo (defaults to a fresh temp directory; never
#    touches this plugin repo's own git state)
examples/plan-aligned/setup.sh

# 2. cd into the path it prints, then load the plugin from this repo
cd <path it printed>
claude --plugin-dir "<path to this plugin>"

# 3. In that session, ask:
#    Can you review my staged changes, including whether it fits our plan?
```

## What to look for

- The review's Plan alignment line should grade the change as **Aligned**.
- It should cite `PLAN.md`'s "Item 3" / retry-logic milestone entry
  specifically, not just assert alignment without a citation.
