# Output contract

Every review produced by this plugin follows this shape. The structure is
fixed so the eval suite's regex graders can check for verdicts and labels
mechanically, not just by judgment.

```markdown
Verdict: Approve with comments
Summary: two sentences on what the change does and the overall impression.
Plan alignment: Partial (implements item 3; adds an unplanned cache, so drift) — or "No context source found; plan alignment skipped"

Required:
- path/to/file.py:42 — [category] why this matters — suggested fix

Nit:
- path/to/file.py:10 — ...

Optional:
- path/to/file.py:88 — ...

FYI:
- path/to/file.py:5 — ...

What's good:
- one or two things the change does well

Not reviewed:
- things out of scope for this review (e.g. "security depth of the new auth
  check — recommend a security-focused review", "performance under load")

Omitted: 3 more Nit-level style points not shown; see the full file list for details.
```

## Rules

- **Verdict** is always exactly one of `Approve`, `Approve with comments`,
  `Request changes` (see `severity.md`).
- **Plan alignment** is always present, even when nothing was found — the
  line explicitly says so rather than being omitted, so a missing-plan case
  is distinguishable from a reviewer that forgot the section.
- **Findings cap at ~10 total** across Required/Nit/Optional/FYI combined,
  ranked by importance. When more exist, the `Omitted:` line says
  how many and of what kind were left out — never silently drop findings
  without saying so.
- Every finding names the category it falls under (one of the eleven in
  `rubric.md`) so the review's structure is auditable, not just prose.
- `What's good` is included whenever there's something genuinely worth
  naming; it's acceptable to omit it only when the change truly has nothing
  notable to praise (rare — say so if that's the case rather than silently
  dropping the section).
- `Not reviewed` is always present. If literally everything in scope was
  reviewed, it says so explicitly ("Nothing excluded; full diff reviewed").
