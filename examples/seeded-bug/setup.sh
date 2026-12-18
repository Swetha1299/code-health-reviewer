#!/usr/bin/env bash
# Builds a tiny demo git repo with a real, seeded bug staged: average()
# divides by len(nums), which is zero for an empty list. This is the same
# scenario as evals/seeded-bug/fixture.sh, kept here as a standalone,
# manually runnable demo that doesn't need `claude plugin eval` or WSL.
#
# Usage: examples/seeded-bug/setup.sh [destination-dir]
#   destination-dir defaults to a fresh temp directory so running this
#   never touches this plugin repo's own git state.

set -euo pipefail

dest="${1:-$(mktemp -d)}"
mkdir -p "$dest"
cd "$dest"

git init -q
git branch -M main
git config user.email "demo@example.com"
git config user.name "demo"
git commit -q --allow-empty -m "init"

cat > calc.py <<'EOF'
def divide(a, b):
    return a / b
EOF
git add -A
git commit -q -m "add divide"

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

echo "Demo repo ready at: $dest"
echo
echo "Next, from any terminal:"
echo "  cd \"$dest\""
echo "  claude --plugin-dir \"<path to this plugin>\""
echo "  # then ask: Can you review my staged changes?"
