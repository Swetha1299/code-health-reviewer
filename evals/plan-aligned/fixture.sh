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
