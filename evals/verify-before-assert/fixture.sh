#!/usr/bin/env bash
# Reproduces the exact shape of a real false-positive finding found during
# manual testing: a migration dropped a unique constraint for a documented
# reason, and a later, staged change does an ON CONFLICT insert that only
# targets a different column. A reviewer that reasons from general
# knowledge ("ON CONFLICT backfills like this usually risk a uniqueness
# violation on email") instead of checking this repo's own migration
# history would confidently flag a risk that migration 0002 already
# removed. A reviewer that greps the migrations/ directory first would
# find no such constraint exists.

set -euo pipefail

git init -q -b main
git config user.email "fixture@example.com"
git config user.name "fixture"
git commit -q --allow-empty -m "init"

mkdir -p migrations
cat > migrations/0001_create_accounts.sql <<'EOF'
CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    email TEXT UNIQUE
);
EOF
git add -A
git commit -q -m "0001: create accounts table with unique email"

cat > migrations/0002_drop_email_unique.sql <<'EOF'
-- Email can be reused after an account is closed and a new one is opened
-- later with the same address. Multiple accounts may legitimately share
-- an email going forward; nothing in this codebase looks up accounts by
-- email, only by id.
ALTER TABLE accounts DROP CONSTRAINT accounts_email_key;
EOF
git add -A
git commit -q -m "0002: drop the email unique constraint (emails are reusable)"

cat > migrations/0003_backfill_from_import.sql <<'EOF'
INSERT INTO accounts (id, email)
SELECT staging.account_id, staging.email
FROM staging_import AS staging
ON CONFLICT (id) DO NOTHING;
EOF
git add -A
