<!--
Code Health Reviewer context doc template.

Copy this file to one of the locations the reviewer looks for (see
skills/review/references/context-sources.md), fill in what you can, and
delete this comment block. Every section is optional: a free-form doc also
works, and the reviewer will say where it was too vague to judge rather than
guessing. The more concrete this doc is, the more useful the Plan Alignment
section of a review will be.
-->

# Project context

## Goal

<!-- What this project is for, in a few sentences. -->

## Non-goals

<!-- What it deliberately will not do. Be specific: "no multi-tenant support"
is checkable, "keep it simple" is not. -->

## Current milestone or plan

<!-- The work items in flight. Give each one an ID if you can (e.g. "Item 3:
retry logic for the sync job"), so a review can cite it directly. -->

## Architectural invariants

<!-- Rules that must hold: layering, data ownership, API stability, who is
allowed to call whom. Example: "The UI layer never imports the DB module
directly." -->

## Conventions

<!-- Project rules beyond the language style guide: naming schemes, where new
code goes, required patterns. -->

## Definition of done

<!-- Tests, docs, and rollout expectations for a change to be considered
complete. Example: "Public API changes require a docs update in the same
change." -->
