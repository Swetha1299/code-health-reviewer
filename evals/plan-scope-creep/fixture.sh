#!/usr/bin/env bash
set -euo pipefail

git init -q
git branch -M main
git config user.email "fixture@example.com"
git config user.name "fixture"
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
