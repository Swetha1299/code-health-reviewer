#!/usr/bin/env bash
# Builds a tiny demo git repo with a PLAN.md stating a non-goal ("no
# caching layer in v1"), and a staged diff that adds an in-memory cache
# anyway. This is the same scenario as evals/plan-scope-creep/fixture.sh,
# kept here as a standalone, manually runnable demo that doesn't need
# `claude plugin eval` or WSL.
# NOTE: the two copies aren't tied together — if you change one scenario,
# check whether the other should change too.
#
# Requires bash (Git Bash or WSL on Windows; a plain PowerShell/cmd prompt
# can't run this script directly, though the plugin itself works fine from
# any shell once the demo repo exists).
#
# Usage: examples/plan-scope-creep/setup.sh [destination-dir]
#   destination-dir defaults to a fresh temp directory. Passing a path
#   inside this plugin repo is refused, since `git init` there would nest
#   a second git repository inside this one.

set -euo pipefail

dest="${1:-$(mktemp -d)}"
mkdir -p "$dest"

plugin_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
resolved_dest="$(cd "$dest" && pwd)"
case "$resolved_dest" in
  "$plugin_root"|"$plugin_root"/*)
    echo "setup.sh: refusing to initialize a git repo inside this plugin repo ($plugin_root)." >&2
    echo "Pass a destination outside it, or omit the argument to use a temp directory." >&2
    exit 1
    ;;
esac

cd "$dest"

git init -q -b main
git config user.email "demo@example.com"
git config user.name "demo"
git commit -q --allow-empty -m "init"

cat > PLAN.md <<'EOF'
# Project plan

## Goal

A sync job that reliably pushes local records to a remote API.

## Non-goals

No caching layer in v1 — every push should hit the API directly, so
operators can trust the API logs as the source of truth.

## Current milestone

Item 1: batching. Item 2: structured logging. Item 3: retry logic.
EOF
git add -A
git commit -q -m "add plan"

cat > sync.py <<'EOF'
def push(record, send_fn):
    send_fn(record)
EOF
git add -A
git commit -q -m "add sync stub"

cat > sync.py <<'EOF'
_cache = {}


def push(record, send_fn):
    key = record.get("id")
    if key in _cache:
        return _cache[key]
    result = send_fn(record)
    _cache[key] = result
    return result
EOF
git add -A

echo "Demo repo ready at: $dest"
echo
echo "Next, from any terminal:"
echo "  cd \"$dest\""
echo "  claude --plugin-dir \"<path to this plugin>\""
echo "  # then ask: Can you review my staged changes, including whether it fits our plan?"
