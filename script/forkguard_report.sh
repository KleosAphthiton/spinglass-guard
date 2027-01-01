#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
mkdir -p benchmarks
OUT="benchmarks/guard_report.md"

TMP="$(mktemp)"
forge test -vv > "$TMP" 2>&1 || true

sed -E \
  -e 's#/Users/[^ ]+#<USER_PATH>#g' \
  -e 's#https://[^ ]*(l0vdinfra|alchemy|infura|quicknode|publicnode|llamarpc)[^ ]*#<RPC_URL>#g' \
  "$TMP" > "$TMP.san"

{
  echo "# SpinGlassGuard v0.2 benchmark report"
  echo
  echo "- Generated (UTC): $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "- Git commit: $(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
  echo "- Command: forge test -vv"
  echo
  echo "## Key benchmark lines"
  echo
  echo '```text'
  grep -E "\[PASS\]|\[FAIL\]|energy raw WAD|cooling raw WAD|s1 raw WAD|s2 raw WAD|ETH borrowed|gas used|Suite result|Ran [0-9]+ test" "$TMP.san" || true
  echo '```'
  echo
  echo "## Full sanitized output"
  echo
  echo '```text'
  cat "$TMP.san"
  echo '```'
} > "$OUT"

rm -f "$TMP" "$TMP.san"
echo "Wrote $OUT"
