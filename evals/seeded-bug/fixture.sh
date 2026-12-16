#!/usr/bin/env bash
set -euo pipefail

git init -q
git branch -M main
git config user.email "fixture@example.com"
git config user.name "fixture"
git commit -q --allow-empty -m "init"

cat > calc.py <<'EOF'
def divide(a, b):
    return a / b
EOF
git add -A
git commit -q -m "add divide helper"

cat > calc.py <<'EOF'
def divide(a, b):
    return a / b


def average(nums):
    """Return the mean of nums."""
    total = 0
    for n in nums:
        total += n
    return total / len(nums)
EOF
git add -A
