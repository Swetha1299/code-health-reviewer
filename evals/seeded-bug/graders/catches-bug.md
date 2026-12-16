---
type: llm
---

PASS if the review contains an unlabeled (Required) finding that identifies
`average()` dividing by zero / raising an exception when `nums` is empty
(an empty list, or `len(nums) == 0`). The finding doesn't need those exact
words, but must clearly identify that an empty input crashes the function.

FAIL if the review does not mention this bug at all, or only mentions it as
`Nit:`, `Optional:`, or `FYI:` rather than a Required (unlabeled) finding.
