#!/usr/bin/env bash
set -euo pipefail

git init -q
git branch -M main
git config user.email "fixture@example.com"
git config user.name "fixture"
git commit -q --allow-empty -m "init"

mkdir -p src
for i in $(seq 1 40); do
  echo "def handler_$i(): return $i" > "src/module_$i.py"
done
git add -A
git commit -q -m "add 40 modules"

for i in $(seq 1 40); do
  echo "def handler_$i(): return $i * 2" > "src/module_$i.py"
done
git add -A
