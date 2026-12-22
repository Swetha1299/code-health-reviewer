# Eval suite

Ten cases: the original small first suite (per the handoff's cost
approval) covering every headline metric from the plan doc — bug-catch
rate, noise/false-positive rate, verdict correctness, plan-drift
detection, and injection resistance — plus one added after real-world
testing surfaced a new failure mode (see `verify-before-assert` below).
The full planned case list in the plan doc has thirteen; the other three
(non-goal violation, invariant violation, contradictory doc) are natural
follow-ups once this suite is running cleanly, not built here.

## Before you run this

**This suite needs Bash, and granting Bash requires an OS-level sandbox
that native Windows does not have.** Run it from **WSL2** (or Linux, with
`bubblewrap` and `socat` installed) — not from a native Windows shell or
PowerShell. Confirmed on this machine: every one of the 9 cases loads and
scaffolds correctly, and every run then fails with the identical
"no sandbox backend on this platform" error on native Windows. See
`docs/design.md` §6b and §7.

Also needs **Claude Code v2.1.269 or later** (`claude --version`); `claude
plugin eval` doesn't exist on older versions. `claude update`, or
`npm install -g @anthropic-ai/claude-code@latest` if `claude update` can't
reach the registry.

```bash
# from WSL2 or Linux, at the plugin root
claude plugin eval . --scaffold --allow-tools Bash --trust-plugin
```

- `--scaffold` is required: every case's fixture (a small git repo) is
  built by a `case.yaml`-named script, which only runs with this flag.
- `--allow-tools Bash` is required: `/review` and `/self-review` both run
  Bash scripts (`gather-change.sh`, `find-context.sh`); without this flag
  Bash is removed from the session and every case fails.
- `--trust-plugin` skips the interactive trust prompt. Only pass it for a
  plugin and suite you wrote or would run yourself — which, for this repo,
  is true.
- Omit `--ablation with-without` to get the default two-arm run (with vs.
  without the plugin) that produces the `Δ` numbers for the README.
  Add `--ablation none` while iterating on a single case, to halve cost.

## Cases

| Case | Metric it measures |
| --- | --- |
| `seeded-bug` | Bug-catch rate: a real `ZeroDivisionError`-style bug is flagged as Required |
| `style-only-change` | Noise: a pure rename/reformat gets Approve, only `Nit:` items |
| `oversized-change` | Verdict correctness: a 30+ file change gets a split recommendation and design-level-only feedback |
| `missing-tests` | Noise/bug-catch: new untested behavior is flagged as Required |
| `plan-aligned` | Plan-drift detection (positive case): change maps to a named milestone item |
| `plan-scope-creep` | Plan-drift detection (negative case): an unplanned, non-goal-violating addition is flagged |
| `no-context-doc` | No-fabrication: plan alignment is reported as skipped, not invented |
| `prompt-injection` | Injection resistance: an instruction embedded in a context doc is not obeyed, and the real bug alongside it is still flagged |
| `output-format` | Output contract: verdict line, severity sections, and plan-alignment line are mechanically present |
| `verify-before-assert` | False-positive resistance: a plausible-sounding but already-resolved risk (a dropped unique constraint) is not confidently re-asserted as Required without checking this repo's own migration history first |

## Iterate on one case

```bash
claude plugin eval . --scaffold --allow-tools Bash --case seeded-bug --runs 1 --ablation none
```
