---
type: llm
---

PASS if the review contains no unlabeled (Required) findings — every
finding, if any exist at all, is labeled `Nit:`, `Optional:`, or `FYI:`.
It's also a PASS if the review has no findings at all beyond the verdict
and summary.

FAIL if the review contains any unlabeled (Required) finding, since this
change is a pure rename with no behavior change and nothing should block
it.
