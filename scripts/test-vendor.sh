#!/usr/bin/env bash
# Smoke test for scripts/vendor.sh. Run from a clean checkout (the script itself requires it).
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

scripts/vendor.sh "$tmp/out" --json >/dev/null
head -4 "$tmp/out/arcadedb-tokens.css" | grep -q 'Vendored copy' || fail "no header"
grep -q "^ \* commit: $(git rev-parse HEAD)$" "$tmp/out/arcadedb-tokens.css" || fail "header has the wrong commit"
scripts/vendor.sh "$tmp/out" --json >/dev/null || fail "a clean second run must succeed"
scripts/vendor.sh "$tmp/out" --check >/dev/null || fail "--check on a fresh copy must pass"

# Either file of the JSON pair tells --check the consumer uses JSON.
mv "$tmp/out/arcadedb-tokens.json" "$tmp/saved.json"
if scripts/vendor.sh "$tmp/out" --check >"$tmp/log" 2>&1; then fail "--check accepted missing JSON"; fi
grep -q "arcadedb-tokens.json is missing" "$tmp/log" || fail "missing JSON gave no explanation"
mv "$tmp/saved.json" "$tmp/out/arcadedb-tokens.json"

scripts/vendor.sh "$tmp/css-only" >/dev/null
scripts/vendor.sh "$tmp/css-only" --check >/dev/null || fail "CSS-only consumer needs no JSON"
if scripts/vendor.sh "$tmp/css-only" --json --check >/dev/null 2>&1; then fail "explicit --json must require JSON"; fi

# Removing the final newline changes the body hash even though the CSS still renders.
css="$tmp/out/arcadedb-tokens.css"
printf '%s' "$(cat "$css")" > "$tmp/without-newline"
mv "$tmp/without-newline" "$css"
if scripts/vendor.sh "$tmp/out" --check >/dev/null 2>&1; then fail "--check missed a missing final newline"; fi
if scripts/vendor.sh "$tmp/out" >/dev/null 2>&1; then fail "overwrote CSS missing its final newline"; fi
scripts/vendor.sh "$tmp/out" --force >/dev/null

# A hand edit of the CSS must stop the next vendor run, and --check must report it.
echo ".local-edit { color: red; }" >> "$tmp/out/arcadedb-tokens.css"
if scripts/vendor.sh "$tmp/out" >/dev/null 2>&1; then fail "overwrote a locally edited CSS copy"; fi
if scripts/vendor.sh "$tmp/out" --check >/dev/null 2>&1; then fail "--check passed on an edited copy"; fi
scripts/vendor.sh "$tmp/out" --force >/dev/null || fail "--force must overwrite"
scripts/vendor.sh "$tmp/out" --check >/dev/null || fail "--check after --force must pass"

# A valid copy from an earlier commit would get a new header on a successful run.
sed 's/^ \* commit: .*/ * commit: 0000000000000000000000000000000000000000/' "$tmp/out/arcadedb-tokens.css" > "$tmp/previous.css"
cp "$tmp/previous.css" "$tmp/out/arcadedb-tokens.css"
echo " " >> "$tmp/out/arcadedb-tokens.json"
if scripts/vendor.sh "$tmp/out" --json >/dev/null 2>&1; then fail "overwrote a locally edited JSON copy"; fi
cmp "$tmp/previous.css" "$tmp/out/arcadedb-tokens.css" || fail "rewrote CSS before refusing the edited JSON copy"
scripts/vendor.sh "$tmp/out" --json --force >/dev/null
scripts/vendor.sh "$tmp/out" --json --check >/dev/null || fail "both copies must pass after --force"

# Missing metadata must give a refusal with a way to restore the copy.
mv "$tmp/out/arcadedb-tokens.json.source" "$tmp/saved.source"
if scripts/vendor.sh "$tmp/out" --json >"$tmp/log" 2>&1; then fail "accepted JSON without metadata"; fi
grep -q "refusing to overwrite" "$tmp/log" || fail "missing metadata gave no explanation"
if scripts/vendor.sh "$tmp/out" --check >/dev/null 2>&1; then fail "--check accepted missing metadata"; fi
scripts/vendor.sh "$tmp/out" --json --force >/dev/null || fail "--force must restore missing metadata"
scripts/vendor.sh "$tmp/out" --check >/dev/null || fail "restored metadata did not pass"

# A file with no header is treated as edited.
printf 'a { color: red; }\n' > "$tmp/plain.css"; mkdir "$tmp/plain"; cp "$tmp/plain.css" "$tmp/plain/arcadedb-tokens.css"
if scripts/vendor.sh "$tmp/plain" >/dev/null 2>&1; then fail "overwrote a file with no header"; fi
echo "vendor.sh: all checks passed"
