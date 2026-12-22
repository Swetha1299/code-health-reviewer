#!/usr/bin/env bash
# Gathers the change to review: the diff, a ranked file list, and a size
# warning. No network calls, no dependencies beyond git and (optionally) gh.
#
# Usage: gather-change.sh [TARGET]
#   TARGET omitted      -> staged changes (git diff --cached); if nothing is
#                           staged, falls back to the working tree diff
#   TARGET=<branch>      -> diff of <branch> against the merge-base with the
#                           repo's default branch
#   TARGET=pr:<number>   -> diff of a GitHub PR, fetched via `gh`
#
# Generated/vendored/lockfile/binary paths are marked SKIM in the file list,
# per Google's guidance that such files can be skimmed rather than read line
# by line, AND their content is excluded from the printed diff entirely (only
# a one-line stat), not just labeled. A path also counts as generated when
# `git check-attr linguist-generated` reports it set, so a repo can mark its
# own generated paths without a script change. This script never fails
# silently: every fallback prints why it happened on stderr.

set -euo pipefail

GENERATED_PATTERNS='(^|/)(vendor|dist|build|node_modules|graphify-out)/|package-lock\.json$|.*\.lock$|yarn\.lock$|pnpm-lock\.yaml$|Cargo\.lock$|go\.sum$'
BINARY_EXTENSIONS='\.(png|jpg|jpeg|gif|ico|pdf|zip|tar|gz|bin|so|dll|exe|woff2?|ttf)$'
LARGE_DIFF_LINES=2000

die() { echo "gather-change: $*" >&2; exit 1; }
warn() { echo "gather-change: warning: $*" >&2; }

is_generated() {
  local f="$1"
  if [[ "$f" =~ $GENERATED_PATTERNS ]] || [[ "$f" =~ $BINARY_EXTENSIONS ]]; then
    return 0
  fi
  [[ "$(git check-attr linguist-generated -- "$f" 2>/dev/null)" == *": set" ]]
}

git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || die "not inside a git work tree. This script only reviews git repositories."

default_branch() {
  # Prefer the remote-tracking ref over a same-named local branch: a local
  # branch can be stale relative to origin, which would silently widen the
  # diff to everything merged into origin's trunk since the local branch
  # last moved, not since this change actually diverged.
  git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null \
    || { git show-ref --verify --quiet refs/remotes/origin/main && echo origin/main; } \
    || { git show-ref --verify --quiet refs/remotes/origin/master && echo origin/master; } \
    || { git show-ref --verify --quiet refs/heads/main && echo main; } \
    || { git show-ref --verify --quiet refs/heads/master && echo master; } \
    || die "couldn't determine the default branch. Pass TARGET explicitly."
}

# Resolves a branch name a human would type (e.g. a PR's source branch) to
# a ref git can actually diff, even when it exists only as a remote-tracking
# branch that was fetched but never checked out locally — the common case
# right after `git fetch origin <branch>`.
resolve_ref() {
  local name="$1"
  for candidate in "$name" "origin/$name" "refs/remotes/origin/$name"; do
    if git rev-parse --verify --quiet "$candidate^{commit}" >/dev/null; then
      echo "$candidate"
      return 0
    fi
  done
  return 1
}

target="${1:-}"
diff_range=""
mode=""

if [[ -z "$target" ]]; then
  if ! git diff --cached --quiet 2>/dev/null; then
    mode="staged"
  else
    warn "nothing staged; reviewing the working tree diff instead"
    mode="worktree"
  fi
elif [[ "$target" == pr:* ]]; then
  pr_number="${target#pr:}"
  if ! command -v gh >/dev/null 2>&1; then
    die "gh is not installed; can't fetch pr:$pr_number. Install gh, or pass a branch name instead."
  fi
  if ! gh auth status >/dev/null 2>&1; then
    die "gh is installed but not authenticated; can't fetch pr:$pr_number. Run 'gh auth login', or pass a branch name instead."
  fi
  mode="pr"
else
  mode="branch"
  base="$(default_branch)"
  resolved_base="$(resolve_ref "$base")" \
    || die "couldn't resolve the default branch '$base' to a commit. Is it fetched locally?"
  resolved_target="$(resolve_ref "$target")" \
    || die "couldn't resolve '$target' to a commit. If it's a remote branch, fetch it first (git fetch origin $target)."
  merge_base="$(git merge-base "$resolved_base" "$resolved_target" 2>/dev/null)" \
    || die "couldn't find a merge-base between '$resolved_target' and '$resolved_base'."
  # This script makes no network calls (part of its trust model), so it can't
  # refresh $resolved_base itself. On an actively-developed trunk, the local
  # copy of it can be minutes old, and a diff computed against a stale base
  # can include content that's already landed on the real default branch by
  # the time anyone reads the review. Surface the base commit so that's
  # checkable instead of silent.
  base_info="$(git log -1 --format='%H (%ci)' "$resolved_base")"
  warn "diffing against '$resolved_base' @ $base_info — this is only as current as your last fetch; run 'git fetch origin' first if $base might have moved"
  diff_range="$merge_base..$resolved_target"
fi

echo "## Mode: $mode"
if [[ "$mode" == "branch" ]]; then
  echo "## Base: $resolved_base @ $base_info (locally fetched state — may be behind the real default branch; this script makes no network calls to check)"
fi
case "$mode" in
  staged)   file_list=$(git diff --cached --name-only) ;;
  worktree) file_list=$(git diff --name-only) ;;
  branch)   file_list=$(git diff --name-only "$diff_range") ;;
  pr)       file_list=$(gh pr diff "$pr_number" --name-only) ;;
esac

[[ -z "$file_list" ]] && die "no changed files found for this target."

file_count=$(wc -l <<< "$file_list" | tr -d ' ')
echo "## Files changed: $file_count"

review_files=()
skim_files=()
echo "## File list"
while IFS= read -r f; do
  if is_generated "$f"; then
    echo "SKIM  $f"
    skim_files+=("$f")
  else
    echo "REVIEW  $f"
    review_files+=("$f")
  fi
done <<< "$file_list"

# Based on REVIEW files only: a change touching many generated/vendored
# files alongside a modest real change isn't "oversized" in the sense that
# matters for review (needs splitting), even though its raw file count is
# large.
if (( ${#review_files[@]} > 30 )); then
  echo "## Size warning: ${#review_files[@]} REVIEW files changed (plus ${#skim_files[@]} skimmed). Recommend splitting; give design-level feedback only."
fi

diff_base=()
case "$mode" in
  staged)   diff_base=(git diff --cached) ;;
  worktree) diff_base=(git diff) ;;
  branch)   diff_base=(git diff "$diff_range") ;;
esac

if [[ "$mode" == "pr" ]]; then
  # gh pr diff has no pathspec filter, so generated-file content isn't
  # excluded here yet. TARGET=<branch-name> (below) gets full filtering;
  # this is a known gap in pr: mode specifically.
  echo "## Diff"
  echo "## Note: pr: mode can't yet exclude generated/vendored files from the diff body; treat the SKIM tags above as a hint, not a guarantee the content below is trimmed."
  gh pr diff "$pr_number"
else
  if (( ${#review_files[@]} > 0 )); then
    review_stat=$("${diff_base[@]}" --shortstat -- "${review_files[@]}")
    echo "## Diff (REVIEW files only; ${review_stat:-0 changes})"
    "${diff_base[@]}" -- "${review_files[@]}"
    total_lines=$(awk '{ for (i=1;i<=NF;i++) if ($i ~ /^[0-9]+$/ && $(i+1) ~ /^(insertion|deletion)/) sum+=$i } END { print sum+0 }' <<< "$review_stat")
    if (( total_lines > LARGE_DIFF_LINES )); then
      echo "## Size warning: $total_lines changed lines across REVIEW files (over $LARGE_DIFF_LINES). Recommend splitting; give design-level feedback only."
    fi
  else
    echo "## Diff (REVIEW files only; none — every changed file was tagged SKIM)"
  fi
  if (( ${#skim_files[@]} > 0 )); then
    echo "## Skimmed files (generated/vendored/binary; content omitted, stat only)"
    "${diff_base[@]}" --stat -- "${skim_files[@]}"
  fi
fi
