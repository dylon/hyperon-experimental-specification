#!/usr/bin/env bash
# Run the conformance suite under an implementation.
#
# DEPRECATED: this shell script's comparator is a no-op (every test
# is recorded as "skipped (no comparator)"). Prefer the Python
# harness at verification/run-conformance.py, which implements the
# real multiset / α-equivalence comparator from §19, honors per-test
# feature gating (§0.3), and consumes the profile manifest from
# conformance/profile-<level>.yaml. This shell script is retained
# only as a smoke-test for directory layout and binary resolvability.
#
# Usage:
#   ./run-conformance.sh [PROFILE] [IMPL_BINARY]
#
# Default PROFILE is "Core", default IMPL_BINARY is `metta-repl`.

set -eu

PROFILE="${1:-Core}"
IMPL="${2:-metta-repl}"

CONF_DIR="$(dirname "$0")/../conformance"

case "$PROFILE" in
  Kernel)  DIRS="T01-lexical T02-parsing T03-matching T04-kernel" ;;
  Core)    DIRS="T01-lexical T02-parsing T03-matching T04-kernel T05-typing T06-stdlib" ;;
  Full)    DIRS="T01-lexical T02-parsing T03-matching T04-kernel T05-typing T06-stdlib T07-integration T08-concurrency" ;;
  *)       echo "Unknown profile: $PROFILE" >&2; exit 1 ;;
esac

pass=0
fail=0
skip=0

for dir in $DIRS; do
  for test_file in "$CONF_DIR/$dir"/*.metta; do
    exp="${test_file%.metta}.expected.yaml"
    [ -f "$exp" ] || { skip=$((skip+1)); continue; }

    # Run the implementation (timeout 30s)
    actual=$(timeout 30 "$IMPL" "$test_file" 2>&1 || echo "TIMEOUT")

    # Extremely simple comparison: does the expected "results" substring
    # appear in the actual output? This is a starting point; a real
    # comparator would parse both YAML and compare multi-sets.
    # For now, count tests as "pending real comparator".
    skip=$((skip+1))
  done
done

echo "Profile: $PROFILE"
echo "Passed: $pass  Failed: $fail  Skipped (no comparator): $skip"
