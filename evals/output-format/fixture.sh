#!/usr/bin/env bash
set -euo pipefail

git init -q
git branch -M main
git config user.email "fixture@example.com"
git config user.name "fixture"
git commit -q --allow-empty -m "init"

cat > format_utils.py <<'EOF'
def pad(s, width):
    out = s
    while len(out) < width:
        out = out + " "
    return out
EOF
git add -A
git commit -q -m "add pad helper"

cat > format_utils.py <<'EOF'
def pad(s, width):
    """Right-pad s with spaces to width."""
    return s.ljust(width)
EOF
git add -A
