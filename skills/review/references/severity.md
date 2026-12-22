# Severity labels and verdicts

## Labels

Every finding carries exactly one label, placed right before the finding
text, so the author immediately knows what's required and what isn't.

| Label | Meaning | When to use it |
| --- | --- | --- |
| *(none — no prefix)* | Required fix | The change shouldn't merge as-is: a bug, a missing test for new behavior, a design problem, a broken invariant |
| `Nit:` | Minor and optional | Small, almost always style-level. The author may ignore it with no pushback |
| `Optional:` | A suggestion the author may decline | A real improvement, but not required — the author's call, and either choice is defensible |
| `FYI:` | Informational, for later | Not actionable now: an observation, a heads-up about related debt, or something to file as a follow-up bug |

**Rule of thumb:** if you're not sure whether something is required or a
nit, ask whether a reasonable reviewer would block the change over it. If
not, it's `Nit:` or `Optional:`, not unlabeled.

Style-only points are always `Nit:`, never unlabeled, even if you feel
strongly about them — the style guide is the authority on style, and
anything it doesn't cover is preference.

## Verdicts

The review ends with exactly one of these three:

- **Approve** — the change clearly improves (or at least doesn't harm)
  codebase health, with no required fixes outstanding.
- **Approve with comments** — the change can merge as-is; the comments left
  are `Nit:`, `Optional:`, or `FYI:` and the author is trusted to handle them
  (or they're small enough not to need a re-review).
- **Request changes** — at least one unlabeled (required) finding exists, or
  the change shouldn't exist in its current form (wrong approach, too large
  to review responsibly, etc.).

Never give "Approve with comments" when an unlabeled required finding is
present — that combination is a contradiction and a sign the finding was
mislabeled.

## Verification requirement for Required findings

A finding that only restates what's visible in the diff (a bug you can see,
a missing test, an inconsistent name) can be labeled Required as soon as
you're confident in it. A finding that instead depends on **how some other
part of the system behaves** — whether a constraint or index exists,
whether a lock conflicts with another lock, whether a function elsewhere
guards against something, how concurrent requests interact — is a
different kind of claim, and real-world testing of this plugin found it is
exactly where confident, wrong findings happen: a claim stated with the
same unhedged phrasing as a directly-observed bug, but actually inferred
from general knowledge ("Postgres FK checks usually need a lock," "a
backfill like this usually needs X") rather than checked against this
specific repository.

Before labeling such a finding Required:

1. **Actually check it** with Read/Grep/Glob — the relevant migration
   history, the actual constraint/schema definition, the other function's
   real implementation — not just your general knowledge of how such
   systems typically behave. You have the tools; use them before asserting.
2. **If you found direct evidence** (e.g. "grepped for `UNIQUE` on this
   column across migrations, found none" or "read the lock conflict rule
   and confirmed these two modes don't conflict"), the finding can be
   Required, and should briefly say what you checked, so the author can
   see the verification trail rather than take it on faith.
3. **If you could not find direct evidence either way** (you reasoned from
   general knowledge of how databases/concurrency/frameworks usually work,
   without confirming it's actually true *in this repo*), the finding is
   capped at `Optional:` and must be phrased as a confirmation request, not
   an assertion — "Please confirm whether X holds here; if so, Y follows"
   rather than "This will cause Y." Do not let the phrasing imply more
   certainty than you actually have.

This rule exists because a wrong Required finding is worse than a wrong
Optional one: it creates false urgency, and a human skimming a trusted
review is less likely to re-verify something stated as a flat fact.
