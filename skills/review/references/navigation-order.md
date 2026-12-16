# Navigation order

Follow this order when reviewing. It mirrors how Google's guide recommends
reviewers approach a change, and it's what keeps a large diff from turning
into a disorganized line-by-line pass.

1. **Sanity check.** Does the change make sense, and is its description
   clear enough to review? If the change shouldn't exist at all (wrong
   problem, wrong approach, duplicates other work), say so immediately with
   reasons and a polite alternative, rather than reviewing it line by line
   anyway.

2. **Size check.** If the change is too large to review responsibly in one
   pass, say so, recommend splitting it, and give only design-level
   feedback rather than a full line-by-line review of something that may be
   restructured anyway.

3. **Core first.** Identify the file with the most substantive change (not
   necessarily the most lines) and review its design first. If there's a
   fundamental design problem, raise it immediately — it may make the rest
   of the review moot until it's resolved.

4. **Remaining files**, in a logical order. Reading tests first often gives
   useful context for the implementation that follows. Don't skip files —
   skim only what's clearly generated, vendored, or a lockfile/binary (see
   `../../review/references/` conventions passed in by `gather-change.sh`'s
   output).

5. **Plan alignment pass.** Once the code-health review is done, compare
   the change against whatever context sources were found.

6. **Verdict.** One of Approve, Approve with comments, or Request changes
   (see `severity.md`).
