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

## 6a. Verified: `displayName` rejected by the installed CLI

The locally installed `claude` CLI is v2.1.111. Despite `displayName` being
a documented `plugin.json` field, `claude plugin validate` on this version
reports it as an **error** ("Unrecognized key"), not the warning the current
docs describe for unrecognized top-level fields on newer versions. `plugin.json`
omits `displayName` for now so the plugin validates cleanly on this
environment's CLI version. Revisit once building against a newer CLI, or
gate it with an `engines` constraint if the field becomes required later.

## 6b. Verified: eval suite mechanics and a Windows blocker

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

## 7. Phase 5 (evals): suite built, execution blocked on this machine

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
  §6b: `A shell tool (Bash or PowerShell) was granted but this machine
  cannot confine it (no sandbox backend on this platform, or it is not
  installed) ... sandbox is enabled but the Windows sandbox is not active
  on this session (feature gate off)`.

This confirms the suite's structure (cases, fixtures, graders) is sound,
but **no case has actually been run end-to-end against the reviewer agent
yet** — there is no real signal yet on whether Haiku catches the seeded
bug, resists the injection, or produces well-formed output. That can only
be measured from WSL2 or Linux. Until then, nothing in `evals/README.md`'s
"what it measures" table is a verified claim, only a hypothesis the suite
is designed to test.

## 7a. Manual demo (`examples/seeded-bug/`)

Interactive testing (no `claude plugin eval`, no sandbox, no WSL) turns out
to work fine on native Windows for trying the plugin by hand: Bash
sandboxing is off by default for ordinary interactive sessions (confirmed
against `https://code.claude.com/docs/en/sandboxing.md`) — it's `claude
plugin eval`'s unattended runs specifically that require the sandbox when
Bash is granted, not interactive use. So `claude --plugin-dir
code-health-reviewer` plus the normal permission prompts works today,
without WSL.

Added `examples/seeded-bug/` as a standalone, git-trackable version of the
`seeded-bug` eval scenario: `setup.sh` builds the demo repo into a
destination directory (defaulting to a fresh temp dir, so running it never
touches this repo's own git state — a nested git repo committed in place
would otherwise show up as a broken gitlink). Smoke-tested: the script
builds the expected staged diff correctly. The review output itself still
hasn't been observed — that's the next concrete step, informally this time
rather than through the eval suite.

## 6. Remaining unverified items (handoff §10)

Still open:
- **Real eval scores.** Needs a WSL2 or Linux run with `--allow-tools Bash
  --scaffold`. This is the top-priority next step before writing any
  numbers into the README.
- Whether the first eval suite is affordable at the planned size, now that
  the model is Haiku (likely cheaper than the plan assumed, but still
  unverified until a real run reports `costUsd`).
- Competitor install and star counts (re-verify before writing the README; they change)
