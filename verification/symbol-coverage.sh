#!/usr/bin/env bash
# Symbol-coverage check.
#
# Validates that every symbol in Appendix B is mentioned in at least
# one spec section outside Appendix B.

set -eu

SPEC_DIR="$(dirname "$0")/../spec"

grep -oE '`[a-zA-Z@_][a-zA-Z0-9_!\?\*\+\-\/\%@#:<>=]*`' "$SPEC_DIR/B-reserved-symbols.md" | \
  sort -u > /tmp/spec-symbols-from-B.txt

echo "=== Checking that each symbol in Appendix B is referenced elsewhere ==="

missing_count=0
for sym in $(cat /tmp/spec-symbols-from-B.txt); do
  # Look for this symbol in any spec file OTHER than B-reserved-symbols.md
  found=$(grep -l "$sym" $SPEC_DIR/*.md | grep -v "B-reserved-symbols.md" | head -1)
  if [ -z "$found" ]; then
    echo "UNREFERENCED: $sym"
    missing_count=$((missing_count + 1))
  fi
done

echo "Total unreferenced symbols: $missing_count"
