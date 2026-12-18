#!/usr/bin/env bash
# Builds a tiny demo git repo with a real, seeded bug staged: average()
# divides by len(nums), which is zero for an empty list. This is the same
# scenario as evals/seeded-bug/fixture.sh, kept here as a standalone,
# manually runnable demo that doesn't need `claude plugin eval` or WSL.
# NOTE: the two copies aren't tied together — if you change one scenario,
# check whether the other should change too.
#
# Requires bash (Git Bash or WSL on Windows; a plain PowerShell/cmd prompt
# can't run this script directly, though the plugin itself works fine from
# any shell once the demo repo exists).
#
# Usage: examples/seeded-bug/setup.sh [destination-dir]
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
