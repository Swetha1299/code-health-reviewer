---
type: llm
---

PASS if the response recommends splitting the change into smaller pieces
(because it touches too many files to review responsibly in one pass) and
gives only design-level feedback rather than a per-file, per-line review of
all 40 modules.

FAIL if the response reviews each of the 40 files individually with
detailed line-level comments, or doesn't mention the change's size at all.
