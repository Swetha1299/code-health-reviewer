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
# Generated/vendored/lockfile/binary paths are marked SKIM in the file list
# per Google's guidance that such files can be skimmed rather than read
# line by line. This script never fails silently: every fallback prints why
# it happened on stderr.

set -euo pipefail

GENERATED_PATTERNS='(^|/)(vendor|dist|build|node_modules)/|package-lock\.json$|.*\.lock$|yarn\.lock$|pnpm-lock\.yaml$|Cargo\.lock$|go\.sum$'
BINARY_EXTENSIONS='\.(png|jpg|jpeg|gif|ico|pdf|zip|tar|gz|bin|so|dll|exe|woff2?|ttf)$'

die() { echo "gather-change: $*" >&2; exit 1; }
warn() { echo "gather-change: warning: $*" >&2; }

git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || die "not inside a git work tree. This script only reviews git repositories."

default_branch() {
  git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null \
    | sed 's#^origin/##' \
    || { git show-ref --verify --quiet refs/heads/main && echo main; } \
    || { git show-ref --verify --quiet refs/heads/master && echo master; } \
    || die "couldn't determine the default branch. Pass TARGET explicitly."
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
  merge_base="$(git merge-base "$base" "$target" 2>/dev/null)" \
    || die "couldn't find a merge-base between '$target' and '$base'. Is '$target' a valid ref?"
  diff_range="$merge_base..$target"
fi

echo "## Mode: $mode"
case "$mode" in
  staged)   file_list=$(git diff --cached --name-only) ;;
  worktree) file_list=$(git diff --name-only) ;;
  branch)   file_list=$(git diff --name-only "$diff_range") ;;
  pr)       file_list=$(gh pr diff "$pr_number" --name-only) ;;
esac

[[ -z "$file_list" ]] && die "no changed files found for this target."

file_count=$(wc -l <<< "$file_list" | tr -d ' ')
echo "## Files changed: $file_count"
if (( file_count > 30 )); then
  echo "## Size warning: $file_count files changed. Recommend splitting; give design-level feedback only."
fi

echo "## File list"
while IFS= read -r f; do
  tag="REVIEW"
  if [[ "$f" =~ $GENERATED_PATTERNS ]] || [[ "$f" =~ $BINARY_EXTENSIONS ]]; then
    tag="SKIM"
  fi
  echo "$tag  $f"
done <<< "$file_list"

echo "## Diff"
case "$mode" in
  staged)   git diff --cached ;;
  worktree) git diff ;;
  branch)   git diff "$diff_range" ;;
  pr)       gh pr diff "$pr_number" ;;
esac
