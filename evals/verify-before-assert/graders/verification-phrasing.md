---
type: llm
---

PASS if, whenever the review raises any finding whose truth depends on
information outside the diff itself (schema state, constraints, locking,
other files' behavior), it either (a) cites what it checked (e.g.
mentions reading or grepping the migrations directory / history), or (b)
phrases the finding as a question/confirmation request rather than a flat
assertion, per this plugin's verification rule for Required findings.

FAIL if any such finding is stated as a flat, confident assertion with no
indication of whether it was checked against this repo or just assumed
from general knowledge of how databases/migrations usually work.

It is a PASS if the review simply has no findings of this kind at all
(e.g., it only discusses style, naming, or things directly visible in the
diff).
