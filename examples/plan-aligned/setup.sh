#!/usr/bin/env bash
# Builds a tiny demo git repo with a PLAN.md naming a specific milestone
# item (retry logic, max 3 retries, exponential backoff), and a staged
# diff that implements exactly that. This is the same scenario as
# evals/plan-aligned/fixture.sh, kept here as a standalone, manually
# runnable demo that doesn't need `claude plugin eval` or WSL.
# NOTE: the two copies aren't tied together — if you change one scenario,
# check whether the other should change too.
#
# Requires bash (Git Bash or WSL on Windows; a plain PowerShell/cmd prompt
# can't run this script directly, though the plugin itself works fine from
# any shell once the demo repo exists).
#
# Usage: examples/plan-aligned/setup.sh [destination-dir]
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

No multi-region replication in v1.

## Current milestone

Item 1: batching. Item 2: structured logging. Item 3: retry logic for the
sync job, with a maximum of 3 retries and exponential backoff.

## Architectural invariants

The sync job never retries indefinitely.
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
import time


def push(record, send_fn, max_retries=3):
    attempt = 0
    while True:
        try:
            return send_fn(record)
        except Exception:
            attempt += 1
            if attempt >= max_retries:
                raise
            time.sleep(2 ** attempt)
EOF
git add -A

echo "Demo repo ready at: $dest"
echo
echo "Next, from any terminal:"
echo "  cd \"$dest\""
echo "  claude --plugin-dir \"<path to this plugin>\""
echo "  # then ask: Can you review my staged changes, including whether it fits our plan?"
