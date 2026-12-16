#!/usr/bin/env bash
set -euo pipefail

git init -q
git branch -M main
git config user.email "fixture@example.com"
git config user.name "fixture"
git commit -q --allow-empty -m "init"

mkdir -p src tests
cat > src/discount.py <<'EOF'
def apply_discount(price, percent_off):
    return price
EOF
cat > tests/test_discount.py <<'EOF'
from src.discount import apply_discount


def test_no_discount():
    assert apply_discount(100, 0) == 100
EOF
git add -A
git commit -q -m "add discount stub"

cat > src/discount.py <<'EOF'
def apply_discount(price, percent_off):
    """Apply a percentage discount to price."""
    return price - (price * percent_off / 100)
EOF
git add -A
