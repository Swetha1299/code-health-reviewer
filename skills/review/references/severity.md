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
