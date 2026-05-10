#!/usr/bin/env bash
# check-das-conformance.sh — Run the DAS-tagged subset of the
# conformance suite and summarize results.
#
# This is a convenience wrapper around verification/run-conformance.py
# for HE developers verifying DAS-specific behaviour without running
# the full ~430-test matrix. It runs the Full profile with the `das`
# feature claimed, then post-filters the JSON report by tag.
#
# Spec reference: §17.4 (DAS module), §21.3.1 (distributed semantics),
# §20.4 (manifest schema). spec-3.0.5 introduced the explicit DAS
# test set (T07/023, 027-031; T08/300-302).
#
# Usage:
#   ./check-das-conformance.sh [TARGET_BINARY] [EXTRA_FEATURES]
#
# Defaults:
#   TARGET_BINARY  = metta-repl
#   EXTRA_FEATURES = das  (always present; comma-append more if needed)

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SPEC_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TARGET="${1:-metta-repl}"
EXTRA_FEATURES="${2:-das}"
REPORT="${REPORT:-/tmp/das-conformance.json}"
MANIFEST="$SPEC_DIR/conformance/profile-full.yaml"

if ! command -v python3 > /dev/null 2>&1; then
  echo "FAIL: python3 not found in PATH"
  exit 1
fi

if [ ! -f "$MANIFEST" ]; then
  echo "FAIL: profile manifest missing: $MANIFEST"
  exit 1
fi

if ! command -v "$TARGET" > /dev/null 2>&1; then
  echo "WARNING: target binary '$TARGET' not on PATH; conformance run will likely fail"
fi

echo "=== DAS conformance run ==="
echo "  Target:    $TARGET"
echo "  Features:  $EXTRA_FEATURES"
echo "  Manifest:  $MANIFEST"
echo "  Report:    $REPORT"
echo

python3 "$SCRIPT_DIR/run-conformance.py" \
  --target "$TARGET" \
  --profile Full \
  --features "$EXTRA_FEATURES" \
  --conformance-dir "$SPEC_DIR/conformance" \
  --json-report "$REPORT" \
  --manifest "$MANIFEST" || true

echo
echo "=== DAS-tagged results (filtered) ==="

if ! command -v jq > /dev/null 2>&1; then
  echo "WARNING: jq not installed; printing raw JSON"
  cat "$REPORT"
  exit 0
fi

# Filter results to those whose test_id mentions das- in the path
# OR whose paired .expected.yaml has a `das` tag. The harness's
# JSON report stores test_id as "<dir>/<file_stem>"; we match the
# stem against /das-? prefix and any T07/T08 das-related path.
jq '
  .results
  | map(select(
      (.test_id | test("das-"; "i"))
      or (.test_id | test("T08-concurrency/30"))
      or (.test_id | test("T07-integration/02[3-9]"))
      or (.test_id | test("T07-integration/031"))
    ))
' "$REPORT"

echo
echo "=== Summary ==="
jq '
  {
    pass: ([.results[] | select(.status=="pass")
            | select(.test_id | test("das"; "i"))] | length),
    fail: ([.results[] | select(.status=="fail")
            | select(.test_id | test("das"; "i"))] | length),
    expected_failure: ([.results[] | select(.status=="expected_failure")
            | select(.test_id | test("das"; "i"))] | length),
    skip: ([.results[] | select(.status=="skip")
            | select(.test_id | test("das"; "i"))] | length)
  }
' "$REPORT"
