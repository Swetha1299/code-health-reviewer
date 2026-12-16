#!/usr/bin/env bash
# Deterministically discovers the v1 context sources and prints their
# content, so finding context isn't left to the model's guessing. No
# network calls except an optional `gh` lookup for a linked ticket.
#
# Usage: find-context.sh [--context PATH] [--pr NUMBER]
#   --context PATH   explicit path to the project context/plan doc
#                     (highest-precedence discovery method for that source)
#   --pr NUMBER       PR number to read for a linked ticket reference
#                     ("Fixes #123" / "Closes #123" in the PR body)
#
# Precedence when sources conflict is a review-time judgment call, not a
# discovery-time one; this script just finds and prints what exists, in
# this fixed order: linked ticket, ADRs, context/plan doc, CLAUDE.md/AGENTS.md.

set -euo pipefail

MAX_LINES=500

explicit_context=""
pr_number=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --context) explicit_context="$2"; shift 2 ;;
    --pr) pr_number="$2"; shift 2 ;;
    *) echo "find-context: unknown argument '$1'" >&2; exit 1 ;;
  esac
done

print_source() {
  local label="$1" path="$2"
  local lines
  lines=$(wc -l < "$path" | tr -d ' ')
  echo "## Source: $label"
  echo "## Path: $path"
  if (( lines > MAX_LINES )); then
    echo "## Truncated: yes ($lines lines; showing headings and recommended-template sections only)"
    grep -nE '^#{1,3} ' "$path" || true
    echo "---"
    grep -niE '^#{1,3} *(goal|non-goals?|current milestone|current plan|architectural invariants?|conventions|definition of done)' -A 20 "$path" || true
  else
    echo "## Truncated: no"
    cat "$path"
  fi
  echo
}

found_any=0

# 1. Linked ticket (via gh, only when a PR number is given and gh is usable)
if [[ -n "$pr_number" ]]; then
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    body=$(gh pr view "$pr_number" --json body --jq '.body' 2>/dev/null || true)
    refs=$(grep -oiE '(fixes|closes|resolves) #[0-9]+' <<< "$body" || true)
    if [[ -n "$refs" ]]; then
      while IFS= read -r ref; do
        issue_num=$(grep -oE '[0-9]+' <<< "$ref")
        issue_body=$(gh issue view "$issue_num" --json title,body --jq '"\(.title)\n\n\(.body)"' 2>/dev/null || true)
        if [[ -n "$issue_body" ]]; then
          echo "## Source: linked ticket (#$issue_num)"
          echo "## Truncated: no"
          echo "$issue_body"
          echo
          found_any=1
        fi
      done <<< "$refs"
    else
      echo "## Source: linked ticket — none referenced in PR #$pr_number's description"
    fi
  else
    echo "## Source: linked ticket — skipped (gh not installed or not authenticated)"
  fi
else
  echo "## Source: linked ticket — skipped (no --pr given)"
fi

# 2. ADRs
adr_dir=""
for d in docs/adr adr; do
  [[ -d "$d" ]] && adr_dir="$d" && break
done
if [[ -n "$adr_dir" ]]; then
  while IFS= read -r f; do
    print_source "ADR" "$f"
    found_any=1
  done < <(find "$adr_dir" -maxdepth 1 -type f -name '*.md' | sort)
else
  echo "## Source: ADRs — none found (checked docs/adr/, adr/)"
fi

# 3. Project context / plan doc
context_doc=""
if [[ -n "$explicit_context" ]]; then
  [[ -f "$explicit_context" ]] || { echo "find-context: --context path '$explicit_context' does not exist" >&2; exit 1; }
  context_doc="$explicit_context"
else
  for candidate in .code-health/context.md PLAN.md ROADMAP.md CONTEXT.md ARCHITECTURE.md docs/plan.md; do
    if [[ -f "$candidate" ]]; then
      context_doc="$candidate"
      break
    fi
  done
fi
if [[ -n "$context_doc" ]]; then
  print_source "context/plan doc" "$context_doc"
  found_any=1
else
  echo "## Source: context/plan doc — none found (checked --context, .code-health/context.md, PLAN.md, ROADMAP.md, CONTEXT.md, ARCHITECTURE.md, docs/plan.md)"
fi

# 4. CLAUDE.md / AGENTS.md
for f in CLAUDE.md AGENTS.md; do
  if [[ -f "$f" ]]; then
    print_source "$f" "$f"
    found_any=1
  fi
done

if [[ "$found_any" -eq 0 ]]; then
  echo "## No context sources found at all. Plan alignment should be skipped and reported as skipped, not fabricated."
fi
