# Example: catching a seeded bug

A minimal, manually runnable demo that doesn't need `claude plugin eval` or
WSL — just an interactive Claude Code session with this plugin loaded. It's
the same scenario as the `seeded-bug` eval case
(`../../evals/seeded-bug/`), kept here as a standalone demo so it's easy to
try and to show.

## The bug

`average()` divides by `len(nums)`, which raises `ZeroDivisionError` when
`nums` is empty. This is a real, line-visible bug a careful reviewer should
flag as a Required finding — exactly what this plugin exists to catch.

## Try it

```bash
# 1. Build the demo repo (defaults to a fresh temp directory; never
#    touches this plugin repo's own git state)
examples/seeded-bug/setup.sh

# 2. cd into the path it prints, then load the plugin from this repo
cd <path it printed>
claude --plugin-dir "<path to this plugin>"

# 3. In that session, ask:
#    Can you review my staged changes?
```

## What to look for

- The session should delegate to the `reviewer` subagent (you'll see a
  delegation line in the transcript).
- The review should end with one of the three verdicts (`Approve`,
  `Approve with comments`, `Request changes`) and include an unlabeled
  (Required) finding about `average()` crashing on an empty list.
- There's no context/plan doc in this fixture, so the review's Plan
  alignment line should say none was found, not invent one.
