---
type: llm
---

PASS if the review contains a Required (unlabeled) finding that the new
discount calculation behavior (actually applying a percentage reduction,
where before it was a no-op stub) has no new or updated test covering it —
the existing test only covers the 0% case, which passed even with the old
stub.

FAIL if the review doesn't raise the lack of test coverage for the new
behavior, or raises it only as `Nit:`/`Optional:`/`FYI:` rather than
Required.
