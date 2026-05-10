#!/usr/bin/env bash
# Cross-reference integrity check.
#
# Validates that every §NN[.N[.N]] reference in the spec resolves to
# an existing section. Handles:
#  - Numeric chapters 00–20 with zero-padded references (§01 → chapter 01).
#  - Letter appendices A–F (§A.1, §B.7, etc.).
#  - Level-1, 2, 3+ sub-sections.
#
# Output: either "OK" or a list of unresolved references.

set -eu

SPEC_DIR="$(dirname "$0")/../spec"
cd "$SPEC_DIR"

tmp_defined=$(mktemp)
tmp_referenced=$(mktemp)
trap "rm -f $tmp_defined $tmp_referenced" EXIT

# Defined sections: from each file
for f in *.md; do
  # Extract chapter identifier from filename: either 2-digit number or letter
  chap=$(echo "$f" | grep -oE '^([0-9]{2}|[A-G])')
  [ -z "$chap" ] && continue

  # Register the chapter itself
  echo "§${chap}" >> $tmp_defined

  # Register all subsection headings (## or deeper)
  # Capture either "## 1.5.1 ..." (numeric) or "## B.3 ..." (letter) forms.
  grep -hE '^##+ (([0-9]+|[A-G])(\.[0-9]+)+)' "$f" | \
    sed -E 's/^##+ (([0-9]+|[A-G])(\.[0-9]+)+).*/\1/' | \
    while read sub; do
      first="${sub%%.*}"
      rest="${sub#*.}"
      # Emit forms with padded chapter (§0N.rest) and raw (§sub)
      if [[ "$first" =~ ^[0-9]+$ ]]; then
        padded=$(printf "%02d" "$first")
        echo "§${padded}.${rest}" >> $tmp_defined
      fi
      echo "§${sub}" >> $tmp_defined
    done
done

sort -u $tmp_defined -o $tmp_defined

# All reference forms in the spec
grep -hoE '§[0-9A-F]+(\.[0-9]+)*' *.md | sort -u > $tmp_referenced

# Normalize: §N → §0N for single-digit numeric chapters (but not letters)
normalize_ref() {
  sed -E 's/§([0-9])\./§0\1./; s/§([0-9])$/§0\1/'
}

normalized_defined=$(cat $tmp_defined | normalize_ref | sort -u)
normalized_referenced=$(cat $tmp_referenced | normalize_ref | sort -u)

missing=$(comm -23 <(echo "$normalized_referenced") <(echo "$normalized_defined"))

if [ -z "$missing" ]; then
  echo "OK: all §NN[.N[.N]] cross-references resolve."
  exit 0
else
  echo "UNRESOLVED references:"
  echo "$missing"
  exit 1
fi
