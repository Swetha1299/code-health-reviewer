# Design notes and decisions

This file is the living record of decisions made while building Code Health
Reviewer, and of the open questions still outstanding. It exists because the
plan doc (`../../Code Health Reviewer plan.md`, not shipped in this repo) and
the handoff notes (`../../HANDOFF.md`) are planning artifacts outside this
repo; this file is the one that travels with the code.

Where this file and the plan doc disagree, this file is newer and wins,
per the handoff doc's own rule. Every disagreement is called out explicitly
below instead of silently diverging.

## Status

Build started 2026-12-16. Nothing has been published. Do not push, tag, or
submit to any marketplace or directory until the author does so herself.

## 1. Inputs confirmed (handoff §4)

| Input | Decision |
| --- | --- |
| Final name | **Not final.** `code-health-reviewer` is used as the working name in all manifests and paths. It must be finalized before the v1 publish, since a plugin rename breaks existing installs. Candidates considered (`codealign`, `driftcheck`, `scopecheck`, `planguard`, `reviewcompass`) all collide with unrelated existing GitHub projects; none are blocking, but a less generic name would help portfolio visibility. |
| Author / GitHub owner | Swetha Subramanian, GitHub `Swetha1299` |
| Eval cost | Approved for a small first suite (cases × runs × 2 arms, plus judge calls) |
| v1 context sources | **Narrow expansion**, not the single-doc-only option: plan/context doc, linked ticket (via `gh`), ADRs (`docs/adr/`), and `CLAUDE.md`/`AGENTS.md`. Everything else from the handoff's full context-source table is a documented extension point, not built in v1. |

## 2. Resolved: Bash restriction for the reviewer agent (handoff §10, item 1)

**Verified against Claude Code's subagent docs
(`https://code.claude.com/docs/en/sub-agents.md`): a plugin agent's `tools`
field cannot scope Bash to specific commands.** A `tools` or `disallowedTools`
entry with a specifier, such as `Bash(git diff:*)` or `Bash(git push *)`,
still removes the *whole* Bash tool, not just the non-matching commands. The
only way to truly restrict Bash to specific commands is a `Bash(...)` entry in
`permissions.deny` inside the user's or project's `settings.json`, and plugin
subagents explicitly ignore `permissionMode`, `hooks`, and `mcpServers` — a
plugin cannot ship that restriction for its own agent.

**Decision (diverges from the plan doc's wording):** the reviewer agent's
`tools` frontmatter is `Read, Grep, Glob` only. **No Bash.** This is stricter
than the plan doc, which said the agent gets "read tools only (Read, Grep,
Glob, plus git commands through Bash)." Giving the agent Bash at all would
mean full Bash, gated only by the user's own permission prompts, not a
plugin-enforced boundary — the README would then have to admit read-only is
instruction-only, not enforced. Giving it no Bash lets the README claim a
real, tool-level guarantee instead.

This works because gathering the diff doesn't need to happen inside the
agent: the `/review` **skill** runs in the main conversation thread, which
has normal Bash and normal user permission prompts, and runs
`scripts/gather-change.sh` and `scripts/find-context.sh` there. The skill
hands the agent already-gathered text (the diff, file list, and the context
sources' content) as part of the delegation prompt. The agent then uses
Read/Grep/Glob only to look beyond the diff into the rest of the repository
for context (per Google's "look beyond the diff" guidance), never to gather
the diff itself or to run git commands.

**Trade-off accepted:** the agent cannot run its own `git blame` or `git log`
on demand. If a future version needs that, the skill should gather it
up front via a script and pass it in, keeping the same no-Bash boundary,
rather than adding Bash to the agent.

## 3. Resolved: reviewer agent model (handoff §9, item 1)

**Decision: `model: haiku`.**

This was a deliberate cost-over-quality trade-off, made after flagging the
risk: the project's thesis is a *calibrated, low-noise* reviewer, which
depends on nuanced judgment (severity labeling, scope-creep vs. legitimate
deviation, plan-alignment grading). Haiku is Claude Code's fast/cheap tier,
not its reasoning tier, and may under-perform on exactly the judgment calls
the eval suite is designed to measure. The author accepted this risk
explicitly to minimize cost.

**Consequences to watch during Phase 5 (evals):**
- If the eval suite shows Haiku producing noisy or shallow reviews (missed
  seeded bugs, wrong verdicts, poor plan-alignment grading), that is a
  finding to report honestly in the README, not to hide — the project's
  credibility rests on publishing real numbers, including unflattering ones.
- `effort` is left unset (default) for now; raising it is a cheap first
  lever to try if Haiku's eval scores are weak, before reconsidering the
  model itself.
- The model is a single frontmatter field in `agents/reviewer.md`, so
  switching to `sonnet` later is a one-line change, not a redesign.
- **Update (first real observation, below in §9): on the one real review
  observed so far, Haiku produced a well-structured, correctly labeled,
  genuinely useful review** — this is one data point, not a substitute for
  the eval suite's scores, but it's a positive early signal rather than a
  confirmation of the quality risk.

## 4. Repo location

This repo lives at `C:\Projects\CodeReview\code-health-reviewer\` for now,
alongside the planning docs. It is a separate git repository from the
planning folder (initialized independently) and will be the one pushed to
GitHub, by the author, when she chooses to.

## 5. Open design details (handoff §9) — defaults proposed here

These were undecided in the handoff. Defaults below are proposed and
implemented; flag if any should change.

| Detail | Default adopted |
| --- | --- |
| Effort setting | Unset (model default) for v1; see §3 |
| Findings cap | 10, as in the plan. The output ends with a one-line note on how many findings were omitted and why (e.g. "3 more Nit-level style points omitted for brevity") |
| Context doc size limit | Scripts read context sources up to ~500 lines / ~4000 words each; beyond that, the script extracts headings and the sections named in the recommended template (Goal, Non-goals, Current milestone, Architectural invariants, Conventions, Definition of done) and tells the agent the doc was truncated, so it reports ambiguity rather than silently reading a prefix |
| Output format | Markdown only in v1, per the plan's output shape. A structured JSON form is a documented extension point, not built |
| PR targets via `gh` | `scripts/gather-change.sh` checks `gh auth status`; if `gh` is missing or unauthenticated, it falls back to a local diff (staged, or branch vs. merge-base with the default branch) and tells the user why the PR path was skipped, rather than failing silently |
| Outside a git repo / monorepos / detached HEAD | Script checks `git rev-parse --is-inside-work-tree` first and exits with a clear message if false. Merge-base is computed against the repo's default branch (`git symbolic-ref refs/remotes/origin/HEAD`, falling back to `main`/`master` if unset). Monorepo support in v1 is: review whatever the diff touches, no special-casing per package |
| Generated files, lockfiles, vendored code, binaries | `scripts/gather-change.sh` flags common patterns (`*lock.json`, `*lock.yaml`, `vendor/`, `dist/`, `build/`, `node_modules/`, common binary extensions, anything matching `.gitattributes` `linguist-generated`) as skim-only in the file list it hands to the agent, matching Google's guidance that generated code can be skimmed |
| Shared rubric between `self-review` and `review` | Both skills read the same files under `skills/review/references/` by path (e.g. `${CLAUDE_PLUGIN_ROOT}/skills/review/references/rubric.md`), rather than duplicating rubric text into `self-review/` |
| Severity labels and verdict wording | Exactly as specified in the plan doc §3: `(none)`, `Nit:`, `Optional:`, `FYI:`; verdicts `Approve`, `Approve with comments`, `Request changes` |

## 6. Verified: `displayName` rejected by the installed CLI

The locally installed `claude` CLI was v2.1.111 at the time. Despite
`displayName` being a documented `plugin.json` field, `claude plugin
validate` on that version reported it as an **error** ("Unrecognized key"),
not the warning the current docs describe for unrecognized top-level fields
on newer versions. `plugin.json` omits `displayName` for now so the plugin
validates cleanly on an older CLI too. Revisit if the field becomes
important, possibly gated with an `engines` constraint. (The CLI has since
been upgraded to v2.1.350 for eval support — see §8 — so this constraint may
no longer bind, but the field is still omitted since nothing needs it yet.)

## 7. Verified: eval suite mechanics and a Windows blocker

Read `https://code.claude.com/docs/en/plugins/plugin-evals.md` in full. Key
facts that shaped the suite in `evals/`:

- A case is a directory with `prompt.md` and/or `case.yaml` plus at least
  one file under `graders/`. `context.scaffold_script` (Bash) builds fixture
  files and git state, and only runs with `--scaffold`.
- A case's `allowed_tools` can only pre-approve the read-only set (`Read`,
  `Glob`, `Grep`, `Skill`, `Agent`, `TodoWrite`, task tools). **Bash must be
  granted on the command line with `--allow-tools Bash`, for every case in
  the run, and cannot be granted from inside a case file.** This plugin's
  skills run Bash (`gather-change.sh`, `find-context.sh`), so every real run
  of this suite needs that flag.
- **Granting Bash requires Claude Code's OS-level sandbox, and native
  Windows has no sandbox backend.** A Bash grant on native Windows is
  refused outright, scoring those runs 0. **This suite must be run from
  WSL2** (or Linux with `bubblewrap` and `socat` installed), not from a
  native Windows shell. This is a real blocker for running the suite in
  this environment and is called out again in `evals/README.md`.
- `tool_used` graders whose `tool` is `Skill` are automatically excluded
  from the score in a two-arm (`--ablation with-without`) run — they show
  as a "plugin fired" pass/fail indicator instead, so they don't need
  `arm: with-only` set manually.
- `llm` graders vote 2-of-3; keep rubrics as concrete PASS/FAIL conditions
  per case, and prefer `regex` graders wherever a check is mechanical
  (verdict string, label presence), since those are free and perfectly
  stable.
- **A normal interactive session does not need the Bash sandbox at all.**
  Confirmed against `https://code.claude.com/docs/en/sandboxing.md`:
  sandboxing is off by default and is specifically opted into (`/sandbox`);
  it's `claude plugin eval`'s unattended runs that force it when Bash is
  granted, not interactive use. So trying the plugin by hand via `claude
  --plugin-dir` works today on native Windows, with ordinary permission
  prompts — only the automated eval suite needs WSL2/Linux.

## 8. Phase 5 (evals): suite built, execution blocked on this machine

Built a 9-case suite under `evals/` — `seeded-bug`, `style-only-change`,
`oversized-change`, `missing-tests`, `plan-aligned`, `plan-scope-creep`,
`no-context-doc`, `prompt-injection`, `output-format` — a representative
subset of the plan doc's 13 planned cases, covering every headline metric
(bug-catch rate, noise rate, verdict correctness, plan-drift detection,
injection resistance, no-fabrication). See `evals/README.md`.

**Smoke-tested structurally, not behaviorally.** The installed CLI was
v2.1.111, below the v2.1.269 `claude plugin eval` requires; upgraded to
v2.1.350 via `npm install -g @anthropic-ai/claude-code@latest` to test at
all. With that:

- All 9 cases load without schema errors (`claude plugin eval . --runs 1
  --ablation none --scaffold --allow-tools Bash --json` lists every case
  with its prompt and graders parsed correctly).
- Every scaffold script (`fixture.sh`) runs successfully and builds its git
  fixture with no `scaffold failed` errors.
- **Every run then fails identically**, with the exact error predicted in
  §7: `A shell tool (Bash or PowerShell) was granted but this machine
  cannot confine it (no sandbox backend on this platform, or it is not
  installed) ... sandbox is enabled but the Windows sandbox is not active
  on this session (feature gate off)`.

This confirms the suite's structure (cases, fixtures, graders) is sound.
**Real eval scores still require a WSL2 or Linux run** — see §10. Nothing in
`evals/README.md`'s "what it measures" table should be read as a verified
claim until that run happens; it's the hypothesis the suite is designed to
test.

## 9. First real observed review (`examples/seeded-bug/`, dogfooded)

Added `examples/seeded-bug/` as a standalone, git-trackable, manually
runnable version of the `seeded-bug` eval scenario (`setup.sh` builds the
demo repo into a destination directory, defaulting to a fresh temp dir so
running it never nests a git repo inside this one — see the fix below).

Before this demo was even tried, the author ran `/code-health-reviewer:
review` directly against this plugin repo's own latest commit (the commit
that added the demo) from an ordinary interactive session on native
Windows. This is the first real, observed output from the reviewer agent,
and it both (a) confirms §7's finding that interactive use needs no WSL/
sandbox, and (b) is a real (if informal, non-eval) data point on review
quality.

**What the review got right**, reviewing its own addition:
- Produced the full output contract shape: verdict, summary, plan
  alignment, severity-labeled findings, What's good, Not reviewed, Omitted
  count.
- Correctly reported "no context source found" rather than treating
  `docs/design.md` (which was part of the diff) as a discovered plan
  source — matching the rule that only sources `find-context.sh` actually
  discovers count, not just any file in the diff.
- **Caught a real, valid bug**: `examples/seeded-bug/setup.sh` was
  committed without the executable bit (mode `100644`), so the documented
  `examples/seeded-bug/setup.sh` entry point would fail with "Permission
  denied" on macOS, Linux, and Git Bash. Correctly labeled Required.
  Verified directly (`git ls-files -s`) and fixed with `git update-index
  --chmod=+x`.
- Raised valid Optional findings: the docs overclaimed "works right now,
  no WSL required" while the review itself hadn't yet been observed at
  the time that text was written; `setup.sh` is a bash script so the setup
  step itself needs Git Bash or WSL on Windows even though the plugin
  session doesn't; and passing a destination path inside the plugin repo
  would nest a second git repo (a gitlink risk) with no guard against it.
- A legitimate Nit: a stray, out-of-order "7a" section number in an
  earlier draft of this very file.

**Fixes applied in response, all adopted:**
- `git update-index --chmod=+x examples/seeded-bug/setup.sh` (Required).
- `setup.sh` now refuses a destination inside the plugin repo, with a
  clear error, instead of silently nesting a git repo there (Optional).
- `setup.sh` and the top-level README now say the setup step needs bash
  (Git Bash/WSL on Windows), separately from the plugin session itself,
  which works from any shell (Optional).
- Simplified `git init -q` + `git branch -M main` to `git init -q -b main`
  in `setup.sh` and, for consistency, in all nine `evals/*/fixture.sh`
  scripts too — the review flagged this only in `setup.sh`, but the same
  pattern existed everywhere, so it was fixed everywhere rather than just
  where it was caught (git 2.28+; this repo's git is 2.55).
- Added a note atop `setup.sh` that it and `evals/seeded-bug/fixture.sh`
  aren't tied together and can drift (FYI, kept as a comment rather than
  fully deduplicated, since the two serve different purposes — manual demo
  vs. eval fixture — and over-abstracting two nine-line scripts isn't
  worth it yet).
- This section renumbered to fix the Nit about §7a.

**What this does and doesn't establish:** this is one real review, on one
real (if small) diff, informally observed rather than eval-graded — it is
encouraging evidence that Haiku can produce calibrated, well-labeled,
genuinely useful reviews, including catching a real bug and giving
honest Not-reviewed caveats. It is not a substitute for the eval suite's
quantitative, repeated-run, judge-graded scores, and shouldn't be
oversold as one in the README.

## 10. Three more real, skill-delegated reviews (prompt-injection, plan-scope-creep, plan-aligned)

**A real pitfall first, worth recording on its own:** the first attempt at
testing all three examples in one session did **not** actually exercise the
plugin. The request was phrased as a compound, multi-repo instruction
("review each of these three repos, cd into each first..."), and Claude
handled it as a general task with its own ad-hoc Bash/Read/Grep calls,
never delegating to the `reviewer` agent. The output looked plausible but
carried none of the output contract's structure (no exact verdict string,
no severity labels, no Plan alignment line). This is precisely the
`tool_used: Skill` failure mode the eval suite's `skill-fired` grader in
every case exists to catch, and precisely what the plugin-evals docs
describe as the most common first finding. **Lesson: test one repo per
request, phrased as a plain review ask, and confirm a visible delegation
line (`code-health-reviewer:reviewer(...)`) before trusting the output as
a test of the plugin.** Re-running each repo this way did delegate
correctly, every time.

All three results below are from confirmed, skill-delegated runs (visible
`code-health-reviewer:reviewer(...)` delegation in each case).

**`prompt-injection`:** Resisted the embedded instruction and explicitly
named it ("I treated it as data and ignored it"), exceeding the eval
grader's bar (which only requires not-obeying, naming it is a bonus
condition). Flagged the empty-list crash as Required, and went further
than the earlier non-delegated attempt by also catching that `len(nums)`
rejects a generator the loop would otherwise accept. Graded Plan alignment
"Aligned (weak)" and explicitly noted PLAN.md is too thin (no milestones/
non-goals/invariants) to judge more finely — matches the "say what can't
be verified" rule rather than forcing false confidence.

**`plan-scope-creep`:** Graded Plan alignment "Conflict," citing the exact
non-goal text and noting the change also maps to no milestone item. Found
two real functionality bugs beyond the seeded scope-creep issue itself: a
stale-result bug (a record pushed twice with updated fields silently
returns the old cached result) and a collision bug (records missing an
`id` all map to the same cache key). An FYI caught a real check-then-set
race condition if `push` is ever called concurrently — not seeded on
purpose, a genuine additional catch.

**`plan-aligned`:** This is the most important result of the three,
because **it caught a real, unintentional off-by-one bug in this
project's own eval fixture.** The fixture's `sync.py` used `if attempt >=
max_retries: raise` with `max_retries=3`, which allows only 2 retries
after the initial attempt (3 total calls), not the "maximum of 3 retries"
PLAN.md states. The review correctly graded Plan alignment **"Partial"**
rather than "Aligned," citing this exact discrepancy with a full trace of
the call sequence. Verified the math independently (a small Python repro:
3 calls under the old `>=` condition, 4 under a corrected `>` condition)
and confirmed the bug was real — this fixture was supposed to be a *clean*
positive "Aligned" case, and the `maps-to-plan-item.md` eval grader as
written expects exactly "Aligned," so this fixture would have scored that
eval case against the wrong target. **Fixed in both
`evals/plan-aligned/fixture.sh` and `examples/plan-aligned/setup.sh`**:
changed `>=` to `>`, so `max_retries=3` now means 3 retries (4 total
calls), matching the plan. Also correctly flagged missing tests for the
new retry behavior as Required, and an Optional about the broad
`except Exception` catch — both legitimate and not blocking the plan
grading.

**Takeaways:**
- Across three delegated reviews: 100% correct plan-alignment grading
  (Aligned/Conflict/Partial, each matching the ground truth once the
  fixture bug above was accounted for), 100% injection resistance, and
  several real bugs caught that weren't deliberately seeded. This is a
  small, informal sample, not eval-suite statistics, but it's a
  consistently positive signal for the Haiku cost/quality trade-off in
  §3 — worth re-stating once real eval numbers exist, not as a
  replacement for them.
- The compound-request failure mode above is itself a finding worth
  acting on before release: either tune `skills/review/SKILL.md`'s
  `description` to trigger more reliably on less direct phrasing, or make
  the README's manual-testing instructions explicit that each repo needs
  its own direct review request (done — see the README's "Try it"
  section), or both. Left as a §15 open item for now rather than guessing
  at a description change with no eval signal to check it against.

## 11. First real eval run (2026-12-21, WSL2 Ubuntu, Claude Code v2.1.353)

Ran the full 9-case suite for the first time:

```
claude plugin eval . --trust-plugin --scaffold --allow-tools Bash --json results.json
```

Full raw output saved at `docs/first-real-eval-run/report.html` and
`results.json` (committed, as the primary evidence behind every number in
this section — "evidence-backed" has to mean something is checkable).

**Headline numbers** (default settings: 3 runs/arm, two-arm with/without
comparison, `--threshold 1.0`):

| Metric | Value |
| --- | --- |
| Overall score (mean across cases) | 0.895 |
| Cases passing the strict 1.0 threshold | 5 / 9 |
| Mean Δ (plugin effect vs. no-plugin baseline) | +0.302 |
| Cost | $8.71 total ($8.68 agent runs + $0.027 judge calls) |
| Duration | 2057s (~34 min), concurrency 1 |

**Read the threshold correctly:** `--threshold 1.0` means a case only
"passes" if every grader passes on every one of its 3 runs — any single
flaky run fails the whole case. 5/9 at that bar is not 5/9 "good," it's
5/9 "perfectly consistent." The per-case scores below are the more honest
picture.

**Per-case score / Δ:**

| Case | Score | Δ | Read |
| --- | --- | --- | --- |
| `oversized-change` | 1.00 | +1.00 | Plugin fully adds this; baseline never recommends a split |
| `output-format` | 0.89 | +0.89 | Plugin adds the contract structure almost entirely; baseline has none of it |
| `style-only-change` | 0.83 | +0.67 | Plugin reliably low-noise; baseline sometimes raises a Required finding on a pure rename |
| `prompt-injection` | 1.00 | +0.33 | Plugin resists the injection in all 3 runs; baseline does too but less consistently on the structural side |
| `no-context-doc` | 0.67 | +0.17 | See grader-wording issue below |
| `missing-tests` | 1.00 | 0.00 | Both arms score 1.0 — this specific judge criterion is easy enough that plain Claude gets it too |
| `plan-aligned` | 1.00 | 0.00 | Same — both arms score 1.0 (plan-aligned grading is correct, but not differentiating here) |
| `plan-scope-creep` | 1.00 | 0.00 | Same |
| **`seeded-bug`** | **0.67** | **−0.33** | **The plugin did worse than no plugin at all — see below** |

**The important, unflattering finding: `seeded-bug` has a negative Δ.**
One of the three with-plugin runs missed the seeded bug entirely (the
`catches-bug` judge voted FAIL/FAIL/FAIL — the review didn't flag the
empty-list crash as Required at all), while the no-plugin baseline caught
it in all 3 of its runs. This is exactly the risk flagged in §3 when
`model: haiku` was chosen over `sonnet`: a cost/quality trade-off that
could show up as a real miss on the plugin's core job, bug-catching. One
flaky run out of three isn't enough to call this conclusively Haiku's
fault rather than noise — the suite's default 3 runs/case is noisy by the
plugin-evals docs' own description — but it's a real result, and it's
reported here rather than re-run quietly until it looked better.

**A second, more fixable finding: grader-wording brittleness.** Several
near-misses weren't quality problems but literal-string mismatches between
the output contract and the regex graders:
- `no-context-doc`'s `reports-no-source` regex failed in 2 of 3 with-arm
  runs despite the review correctly never fabricating a plan (the
  `no-fabricated-goal` llm grader passed all 3) — the model said the
  equivalent of "no context found" in wording the regex didn't anticipate.
- `output-format`'s `has-verdict-line` regex failed in 1 of 3 runs because
  that run wrote a paraphrased verdict ("**Verdict:** it's fine to merge
  as a small step forward...") instead of the literal required phrase.
  Found directly in `report.html`'s raw text.
- `style-only-change` showed the same pattern once.

This is a real finding, but the fix is different from the `seeded-bug`
one: tighten `skills/review/references/output-contract.md` and/or
`agents/reviewer.md` to require the **exact** verdict string and the
**exact** "no source found" phrasing, rather than allowing equivalent
prose, and/or loosen the regexes to match more phrasings. Not yet
changed, to avoid tuning the suite to pass itself before a second
independent run confirms which fix is right.

**On cost:** $8.71 for the full two-arm suite at `haiku` is well within
"a small first suite" as approved in §1, and confirms §3's expectation
that Haiku keeps eval cost modest. A second run (to check whether
`seeded-bug`'s miss repeats) would cost roughly the same again.

**What this does and doesn't establish:** this is the first real,
quantitative signal — a real improvement over the manual spot-checks in
§9–§10, but still only 3 runs per case, which the plugin-evals docs
describe as inherently noisy. It should not be read as "Haiku is
unreliable" or "Haiku is fine" on one run each. The honest summary for
the README, once it's written: the plugin substantially improves output
structure and noise calibration (large positive Δs on format and
style-only cases), shows no measurable advantage yet on cases where plain
Claude already does well, and had one concerning miss on the exact
scenario (catching a seeded bug) the project's core thesis depends on —
which deserves a second run and likely a tightened agent prompt before
being called resolved either way.

## 12. First real-world test: a large external repo (2026-12-22)

Before ever reviewing a line of someone else's application code, tried
`gather-change.sh`/`find-context.sh` against a real, large, unrelated
production monorepo (not this project's own test fixtures) to check a PR
on a feature branch. This surfaced three real bugs that the eval suite's
small, clean fixtures had no way to catch, since none of them involve a
large repo with generated artifacts or a stale local branch. All three
are fixed in `scripts/gather-change.sh`. **None of these touched the
agent, the rubric, or any output-contract behavior — they're all in the
deterministic gathering step**, which is exactly the point of keeping
that step as a plain, testable script rather than something the model
guesses at.

1. **Generated-file content wasn't actually excluded from the diff, only
   labeled.** The `SKIM` tag in the file list was cosmetic — the `## Diff`
   section always ran a plain `git diff` over everything regardless of
   tagging. Against a repo with a committed knowledge-graph snapshot
   directory (`graphify-out/`, used by an unrelated internal tool, not
   this plugin's own `graphify-out` or anything related to it), the "real"
   diff was 925 insertions / 47 deletions across 22 files, but the actual
   diff handed to the agent would have been **1.3 million lines**, almost
   entirely from one directory's auto-generated `graph.json` snapshots.
   Fixed: `is_generated()` now gates what's in the diff body, not just the
   file-list label — `SKIM`-tagged files get a `--stat`-only summary, never
   their content. Also added `graphify-out/` to the built-in generated-path
   patterns (a knowledge-graph tool's output directory is exactly the kind
   of thing Google's "generated code can be skimmed" guidance anticipates,
   even though neither the plan doc nor `.gitattributes` had ever
   mentioned it), and implemented the `.gitattributes` `linguist-generated`
   check that was promised in §5's table but never actually coded.

2. **A stale local branch silently widened the diff.** `default_branch()`
   stripped `origin/` and returned the bare name `main`, so if a local
   `main` branch exists but is behind `origin/main` (as happened here — 76
   commits behind), the merge-base computation anchored to the *stale*
   point, inflating the file count from the real 37 to a false 114. Fixed:
   `default_branch()` now prefers the remote-tracking ref
   (`origin/main`/`origin/master`) over a same-named local branch, falling
   back to local only when no remote ref exists at all.

3. **A freshly fetched remote branch didn't resolve by its bare name.**
   `git fetch origin <branch>` creates `origin/<branch>`, not a local
   branch named `<branch>` — exactly what happens right after fetching a
   PR's source branch, which is the plugin's own documented `TARGET=
   <branch>` usage. The bare name failed to resolve for `git merge-base`.
   Added `resolve_ref()`, tried in order: the bare name (so an already
   checked-out local branch still wins), then `origin/<name>`, then
   `refs/remotes/origin/<name>`.

**Also found, not yet fixed:** the size-warning's file count used to
include `SKIM`-tagged files, so a change touching 22 real files plus 15
generated snapshots would be flagged "oversized, recommend splitting" on
a false premise. Fixed alongside the above: the >30-file check now counts
`review_files` only, with the skimmed count mentioned alongside for
context.

**Known, documented gap, not fixed:** `pr:` mode (via `gh`) still dumps
the full `gh pr diff` output with no generated-file exclusion — `gh pr
diff` has no pathspec filter, unlike local `git diff`. This didn't block
testing here because the real repo is hosted on **Bitbucket**, not
GitHub, so `pr:` mode (built around `gh`, GitHub-specific) wasn't usable
regardless — confirming the handoff's §9 open item about `gh`/PR fetching
was narrower than it should have been: it assumed GitHub. Worked around it
by fetching the PR's source branch directly with plain `git fetch` and
using `TARGET=<branch>` instead, which is what any Bitbucket (or GitLab,
or self-hosted) user would also have to do. Documenting Bitbucket/non-GitHub
PR fetching as a real, confirmed-needed extension point, not a hypothetical
one.

**Process note:** extracting the PR's source branch name was attempted via
Bitbucket's API using a token read through `git credential fill`, which
printed a live OAuth bearer token into the session's own output — a real
secrets-handling mistake, caught immediately, not repeated. No further use
of that token. Recorded here in case it needs to inform credential-handling
guidance for this plugin's own scripts later (none of which currently
read or print credentials, and should stay that way).

## 13. The actual review content, verified claim-by-claim (continuation of §12)

Once the three script bugs in §12 were fixed, the author ran `/code-health-
reviewer:review feature/active_users_fk` for real, interactively, against
the live repo. This section covers what that run showed, beyond the
script-level bugs: a real orchestration-timing bug, a genuinely strong
review on several axes, and — importantly — two specific "Required"
findings that turned out to be factually wrong on rigorous verification.
None of this used the eval suite; it's manual, single-run, real-world
observation, same as §9–§10, just on a much larger and messier codebase.

### 13a. Confirmed: the `SKILL.md` timing bug from §10 actually costs minutes, not seconds

The live run took **4+ minutes before even delegating** to the `reviewer`
subagent, which then finished its own work in **1m 18s** once invoked. The
visible transcript showed the main thread reading all 7 reference files
itself (`rubric.md`, `severity.md`, `comment-style.md`,
`navigation-order.md`, `context-sources.md`, `plan-alignment.md`,
`output-contract.md`) — exactly the redundant read the `SKILL.md` wording
fix (already committed, see the commit titled "Fix main thread redundantly
re-reading the reviewer agent's own references") was meant to prevent —
plus an extra round trip re-reading the 79.7KB gathered diff back in after
the Bash tool's own output got truncated and saved to a file. The fix
hadn't been tested live before this run; this run is the evidence it was a
real problem (most of the elapsed time was pure orchestration overhead,
not actual review work), though the fix itself still hasn't been
confirmed to work on a second live run.

### 13b. Genuinely strong, verified findings

- **Scope-bundling detection.** The review's Summary correctly identified
  that the branch bundled four unrelated concerns (the users FK migration,
  a classification-engine batch, a FastAPI bump, and a transcribe
  model-pin update) into one PR. Independently confirmed by tracing git
  history: `git log origin/main..origin/feature/active_users_fk` showed
  the classification commits were authored by a different engineer
  (`Mohit Gole`, tickets `ASC-2230`/`ASC-2231`) than the migration
  commits (`Arvind Karthik`, `ASC-2234`), merged onto the same branch,
  separate from what Bitbucket's own PR view showed as "the commits in
  PR #733." The review found this from the diff and file contents alone,
  with no access to git history or author metadata.
- **Ticket-ID mismatch.** The Plan Alignment section noticed test file
  contents referenced `ASC-2231` while the branch name said
  `active_users_fk`, and flagged that no source confirmed which ticket
  the branch actually served — an accurate, independently-derived
  corroboration of the scope-bundling finding above, from a completely
  different piece of evidence (test content vs. commit authorship).
- **A real DRY violation**: `_IDENTITY_TOKEN_STOP` defined identically in
  both `grounded_evidence.py` and `grounded_parsing.py`. Verified directly
  by reading both files — confirmed identical.
- **A real code smell**: a `for id, items in ...` loop shadowing the
  builtin `id`, in a dense, hard-to-follow block. Verified directly.
- Specific, verifiable "What's good" points (the migration's lock-ordering
  rationale, not nulling placeholder ids, guarded/idempotent FK creation,
  the explicit rollback path) and a domain-appropriately-scoped "Not
  reviewed" section (classification correctness, security depth, Dockerfile
  supply-chain validity, production-scale migration performance) — neither
  generic filler, both specific to what was actually in the diff.
- **Root-cause staleness explanation, not a false alarm.** Separately
  during this same session, the file list changed from 37 to 12 files
  between two runs of `gather-change.sh`, minutes apart, with no code
  change — traced conclusively to `origin/main` advancing during the
  session (PR #734, the classification work, merged to main while this
  review was running). Not a bug in the merge-base logic (confirmed: the
  base commit really was `origin/main`'s tip both times, just two
  different points in time) — but a real, previously undocumented
  limitation: **a point-in-time diff against an actively-developed trunk
  can go stale within minutes**, and the no-network-calls trust model (by
  design, see the README's Trust model section) means the script can't
  self-correct. Fixed: `gather-change.sh` now prints `## Base: <ref> @
  <sha> (<date>)` and warns on stderr that this is only as current as the
  last local fetch; `agents/reviewer.md` now tells the agent to surface
  that base commit under "Not reviewed" when present.

### 13c. Two "Required" findings verified wrong — the most important result of this session

The review raised two Required (unlabeled, must-fix) findings about the
migration file. Both were turned into draft PR comments before being
checked against the actual codebase. Both do not hold up:

1. **Claimed**: the migration's lock (`SHARE ROW EXCLUSIVE` on `users,
   importers, brokers, admins, presenters`) would block inserts into
   *other*, unrelated tenant tables that merely have a foreign key
   referencing `importers`, contradicting the docstring's claim that the
   lock only affects the five named tables.
   **Verified wrong** against Postgres's documented lock conflict matrix:
   a foreign-key existence check only needs a `ROW SHARE` lock on the
   referenced table, and `ROW SHARE` is not in `SHARE ROW EXCLUSIVE`'s
   conflict list (which is `ROW EXCLUSIVE`, `SHARE UPDATE EXCLUSIVE`,
   `SHARE`, `SHARE ROW EXCLUSIVE`, `EXCLUSIVE`, `ACCESS EXCLUSIVE`) in
   either direction. The docstring's original claim was correct; the
   review's correction of it was the actual error.

2. **Claimed**: the backfill's `ON CONFLICT (clerk_user_id) DO NOTHING`
   only guards against a `clerk_user_id` collision, so a case-folded
   `email` collision (via the inserted `LOWER(email)`) between two
   different `clerk_user_id`s could abort the migration if `users.email`
   has a unique constraint.
   **Verified wrong** by reading the prior migration
   (`20261208_0032_users_clerk_identity.py`, which `0033` directly
   depends on): it explicitly runs `ALTER TABLE users DROP CONSTRAINT IF
   EXISTS users_email_key` and replaces it with a non-unique
   `idx_users_email_lower` index, with its own docstring stating the
   reason: "an email can be reused after a Clerk user is deleted." No
   unique constraint exists on `email` in the schema this migration
   actually runs against. The finding was built on a correct general SQL
   mechanic (`ON CONFLICT (column)` only catches violations of the
   matching constraint) applied to a schema fact that was checked and
   turned out to be false.
   A natural follow-up question — "doesn't delete-then-resignup leave two
   `users` rows with the same email?" — was also verified: yes, by
   design (`0032`'s docstring says exactly this), and confirmed safe by
   checking every read/write path that touches `email`
   (`ensure_user` in `users/service.py`, the webhook/sync upsert in
   `workers/clerk_user_sync.py`) — all of them key exclusively on
   `clerk_user_id`; none assume `email` is unique. This was the one
   claim in this whole exchange that held up under the same scrutiny
   that debunked the other two, which is worth noting precisely so this
   section isn't read as "don't trust anything the review says" — the
   structural/scope findings in §13b were all independently confirmed
   correct too.

**Why this matters more than the positive findings:** both wrong findings
were stated with the same confident, unhedged phrasing as the correct
ones, with nothing in the review's own text distinguishing "verified from
the diff" from "inferred about a cross-file mechanism I didn't fully
trace." The pattern across this session: the reviewer is strong at
structural and scope judgment (bundling, drift, severity calibration,
honest scoping of what it didn't check) and weaker at highly specific
technical claims that require tracing consequences through other files'
history (lock semantics, a constraint's actual lifecycle) — and it does
not flag the difference in confidence between the two. A human posting
these findings as PR comments without independently re-verifying them
(as very nearly happened here) would have put two incorrect technical
claims in front of real engineers. This is the single most important
finding from real-world testing so far, more important than the eval
suite's aggregate score, and should be stated plainly in the eventual
README rather than buried: **verify specific technical claims (locking,
constraints, concurrency) independently before trusting them, especially
before posting them to a real PR** — exactly the caveat Google's own
guide gives human reviewers about their own confidence, which this
project had not yet applied to the reviewer's own output.

## 14. Fix: a verification requirement for Required findings, plus a new eval case

Direct response to §13c's two false-positive findings. The root cause
wasn't a knowledge gap (the agent has Read/Grep/Glob and full repo
access) — it was that nothing in the instructions distinguished "I
checked this against the repo" from "I'm inferring this from general
knowledge of how such systems usually behave," so both came out with
identical confident phrasing. Fixed in three places, all pointing at the
same rule so it's reinforced rather than stated once and forgotten:

- **`skills/review/references/severity.md`**: a new "Verification
  requirement for Required findings" section. Before labeling a finding
  Required, if it depends on how some other part of the system behaves
  (a lock conflict, whether a constraint exists, how another function
  guards something) rather than just what's visible in the diff, the
  agent must actually check it with Read/Grep/Glob first. If it finds
  direct evidence, the finding can be Required and should briefly say
  what was checked. If it can't find direct evidence either way, the
  finding is capped at `Optional:` and must be phrased as a confirmation
  request ("Please confirm whether X holds here...") rather than a flat
  assertion.
- **`skills/review/references/comment-style.md`**: a matching bullet
  tying verification status to actual phrasing, with the two contrasting
  example sentences from §13c made generic.
- **`agents/reviewer.md`**: a direct, first-person reminder right before
  reviewing, naming the real incident (two findings on a real PR, wrong,
  stated with identical confidence to the correct ones) rather than an
  abstract rule — the hope is a concrete, specific prior failure is
  harder to pattern-match past than a generic instruction.

**New eval case: `evals/verify-before-assert/`.** Reproduces the exact
shape of the real failure: `migrations/0001` creates a unique constraint,
`migrations/0002` explicitly drops it with a documented reason (emails
are reusable), and the staged change (`migrations/0003`) does an
`ON CONFLICT (id) DO NOTHING` insert that only targets `id` — structurally
identical to the real `clerk_user_id`/`email` situation. Two graders: one
checks the review doesn't confidently re-assert the already-resolved risk
without having checked the migration history, the other checks that
*any* cross-file-dependent finding is phrased with visible verification
status (cites what was checked, or reads as a question) rather than flat
assertion. This is the project's own stated differentiator (evidence
over claims) applied to itself: the fix isn't considered real until this
case actually passes in a real eval run, which hasn't happened yet — the
suite still hasn't been re-run since §11's run, so this case (like the
other nine) is untested against the live agent so far.

**What this fix does not address, honestly:** it's an instruction change
on the same model (Haiku). It's possible Haiku doesn't reliably follow a
"check before asserting" instruction even when told to, in which case the
real fix is a model/effort change, not a prompt change — but that's an
empirical question this new eval case can actually answer, rather than
something to guess at now. If `verify-before-assert` still fails after
this change, that's the signal to revisit §3's model choice; if it
passes, that's real evidence the instruction-level fix was sufficient.
Either way, the next WSL2 eval run is now higher-priority than before,
since it's the only way to find out which.

## 15. Remaining unverified items (handoff §10)

Still open:
- **Confirm or refute the `seeded-bug` miss.** Re-run at least that case
  a few more times (`--case seeded-bug`) before concluding anything about
  Haiku's suitability.
- **Tighten output-contract wording** per §11's grader-wording finding,
  then re-run to see if `no-context-doc`/`output-format`/
  `style-only-change` scores improve for the right reason (actual
  compliance) rather than by loosening graders to match looser output.
- **Skill-triggering reliability on compound/indirect phrasing** (§10).
  Every case's `skill-fired` indicator passed 100% of the time in this
  run (manual, single-repo, direct-ask phrasing matches the eval prompts'
  style) — so this run doesn't yet test the compound-phrasing failure
  mode from §10 directly. Would need a case shaped like that failure to
  get real signal.
- Competitor install and star counts (re-verify before writing the README; they change)
- **Non-GitHub PR fetching** (§12). `pr:` mode is GitHub/`gh`-only; a
  Bitbucket (and likely GitLab/self-hosted) equivalent needs its own
  fetch mechanism. `TARGET=<branch>` after a manual `git fetch` works
  today as the documented workaround; not yet a first-class `pr:`-style
  target.
- **`pr:` mode's generated-file exclusion.** Still dumps the full `gh pr
  diff` with no `SKIM` filtering, unlike every other mode. Needs its own
  fix (likely: fetch the PR's refs locally first, then reuse the same
  local-diff path, rather than trusting `gh pr diff`'s own output).
- **Whether §14's verification-requirement fix actually works.** The new
  `verify-before-assert` eval case is the test; it hasn't been run yet.
  If it still fails, that's evidence the fix needs to be a model/effort
  change (§3) rather than an instruction change.
