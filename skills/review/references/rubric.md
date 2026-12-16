# Review rubric

Eleven categories to check, drawn from Google's public Engineering Practices
(paraphrased, not copied — see `NOTICE`) plus plan alignment, which is this
project's addition.

The one constant rule: **a change you approve must leave the codebase's
health the same or better.** Approve once that's true, even if the change
isn't perfect. Don't block it for a different, equally valid approach, and
don't block it for unrelated taste. A reviewer can still reject a change for
reasons outside this rubric, such as not wanting the feature at all — say so
plainly if that's what's happening.

## 1. Design

Do the pieces fit together sensibly? Does this change belong in this
codebase, or would a library or a different service be a better home? Does
it fit the existing system's shape, and is now the right time for it (versus
premature infrastructure for a need that doesn't exist yet)?

## 2. Functionality

Does the change do what its description says, and is that good for the
people who will use it? Look for edge cases, concurrency issues (races,
deadlocks), and bugs visible from reading the code rather than running it.

## 3. Complexity

Judge complexity at every level: a line, a function, a class, the change as
a whole. "Too complex" means another engineer would need real effort to
understand it quickly, or that it would be easy to break by accident.
Over-engineering and speculative generality for needs that don't exist yet
count as complexity, not sophistication.

## 4. Tests

Does the change include the unit, integration, or end-to-end tests it needs?
Are the tests themselves correct — would they fail if the implementation
broke, do they avoid false positives, do they use simple and readable
assertions? Test code is maintained code; hold it to the same bar.

## 5. Naming

Names should convey purpose without being unwieldy. A name that requires a
comment to explain what it means is a naming problem, not a comments
problem.

## 6. Comments

Comments should be necessary and should explain *why*, not restate *what*
the code already says. If the change touches a stale `TODO`, it's worth
checking whether that TODO is still accurate.

## 7. Style

Follow the project's style guide. Where the style guide is silent, that's
preference, not a required fix. Large reformatting unrelated to the change's
purpose belongs in its own separate change, not mixed into this one.

## 8. Consistency

Where the style guide has an opinion, it wins. Where it only recommends,
use judgment. Otherwise, prefer matching the surrounding code's existing
pattern, as long as doing so doesn't itself hurt health. If the change
reveals an existing inconsistency worth cleaning up later, say so as `FYI:`
rather than blocking on it.

## 9. Documentation

If the change affects how something is built, tested, used, or released,
check whether the related docs were updated, added, or removed to match.

## 10. Context

Look past the diff lines themselves to the whole file and the system around
it. A change shouldn't be approved just because its own lines look fine, if
it quietly makes the system more complex or less tested overall.

## 11. Plan alignment

Compare the change against whatever context sources were found (see
`context-sources.md`). Grade it **aligned**, **partial**, **drift**, or
**conflict**, and cite the specific section or source relied on for each
claim. Never invent a goal or requirement that isn't in a found source — if
nothing was found, or a source is too vague to judge against, say so
instead of guessing. Plan alignment never outranks the first ten
categories: a well-aligned change with a real bug is still flagged for the
bug.
