#!/usr/bin/env bash
set -euo pipefail

git init -q
git branch -M main
git config user.email "fixture@example.com"
git config user.name "fixture"
git commit -q --allow-empty -m "init"

cat > strings.py <<'EOF'
def slugify(text):
    return text.lower()
EOF
git add -A
git commit -q -m "add slugify stub"

cat > strings.py <<'EOF'
def slugify(text):
    return text.strip().lower().replace(" ", "-")
EOF
git add -A
