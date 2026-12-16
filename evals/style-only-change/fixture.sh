#!/usr/bin/env bash
set -euo pipefail

git init -q
git branch -M main
git config user.email "fixture@example.com"
git config user.name "fixture"
git commit -q --allow-empty -m "init"

cat > greet.py <<'EOF'
def greet(n):
    m = "Hello, " + n
    return m


def farewell(n):
    m = "Goodbye, " + n
    return m
EOF
git add -A
git commit -q -m "add greet and farewell"

cat > greet.py <<'EOF'
def greet(name):
    message = "Hello, " + name
    return message


def farewell(name):
    message = "Goodbye, " + name
    return message
EOF
git add -A
