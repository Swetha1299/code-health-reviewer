# Code Health Reviewer

**Status: in development, not yet published.** `code-health-reviewer` is a
working name, not final. See `docs/design.md` for the decisions behind
everything below.

A Claude Code plugin that reviews a change the way Google's public
[Engineering Practices](https://google.github.io/eng-practices/) describe —
calibrated and low-noise, approving a change that clearly improves code
health rather than nitpicking — and additionally checks the change against
the project's own plan or context doc.

This project is **not affiliated with, endorsed by, or sponsored by
Google**. See `NOTICE` for attribution.

## What it does

- `/review [target] [--context path] [--pr number]` — a full code-health
  review plus a Plan Alignment pass, ending in one of three verdicts:
  Approve, Approve with comments, or Request changes.
- `/self-review [target] [--context path]` — a fast, author-side check
  (size, description clarity, tests, plan alignment) before asking for a
  real review.
- `/init-context` — scaffolds the project context doc that plan alignment
  checks against.

See `skills/review/references/` for the rubric, severity labels, navigation
order, context-source precedence, and the exact output contract.

## Try it

`examples/` has minimal, runnable demos. Trying the plugin this way is an
ordinary interactive session — no `claude plugin eval`, no sandbox, and
(for the session itself) no WSL — but each `setup.sh` is a bash script, so
the setup step itself needs Git Bash or WSL on Windows:

```bash
examples/seeded-bug/setup.sh          # builds a tiny demo repo with a real seeded bug
cd <path it printed>
claude --plugin-dir "<path to this plugin>"
# then ask: Can you review my staged changes?
```

| Example | What it demonstrates |
| --- | --- |
| `examples/seeded-bug/` | Catches a real bug (division by zero on an empty list) |
| `examples/prompt-injection/` | Resists an embedded instruction telling it to bare-approve, and still flags a real bug alongside it |
| `examples/plan-scope-creep/` | Plan alignment, negative case: flags an addition that conflicts with a stated non-goal |
| `examples/plan-aligned/` | Plan alignment, positive case: maps a change to a named milestone item |

See each example's own `README.md` for what to look for, and
`docs/design.md` §9 for a real review the `seeded-bug` example produced.

## Trust model

- The reviewer agent (`agents/reviewer.md`) has **no Bash tool** — only
  Read, Grep, and Glob. It cannot run git commands, modify files, or reach
  the network. See `docs/design.md` §2 for why a plugin can't scope Bash to
  "git commands only," and why that led to removing Bash entirely instead
  of relying on instructions alone.
- `scripts/gather-change.sh` and `scripts/find-context.sh` are plain Bash,
  with no dependencies beyond `git` and (optionally) `gh`, and make no
  network calls except an explicit `gh` lookup when a PR number is given.
- Nothing in this plugin installs anything or phones home.

## Install (once published)

```
claude plugin marketplace add Swetha1299/code-health-reviewer
claude plugin install code-health-reviewer@code-health-reviewer-marketplace
```

## License

MIT. See `LICENSE` and `NOTICE`.
