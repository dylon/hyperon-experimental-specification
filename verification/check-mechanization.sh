#!/usr/bin/env bash
# check-mechanization.sh — Verify the Rocq mechanization builds
# cleanly and contains no Admitted.
#
# Per spec-3.0 user constraint: "Absolutely no admissions in Rocq
# proofs! You may include axioms for well known proofs that can be
# cited for review."
#
# This script:
# 1. Builds the mechanization via the Makefile.
# 2. Runs `make check-no-admit` to verify no Admitted and all Axioms
#    have citations.
# 3. Exits 0 on success, non-zero on failure.
#
# For memory-safe compilation on large proofs (future spec versions),
# invoke as:
#   systemd-run --user --scope -p MemoryMax=96G -p CPUQuota=1800% \
#     -p IOWeight=30 -p TasksMax=200 ./verification/check-mechanization.sh

set -eu

SPEC_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MECH_DIR="$SPEC_DIR/mechanization"

if [ ! -d "$MECH_DIR" ]; then
  echo "FAIL: mechanization directory not found: $MECH_DIR"
  exit 1
fi

if ! command -v coqc > /dev/null 2>&1; then
  echo "SKIP: coqc not found in PATH. Install Rocq 9.x to enable this check."
  exit 0
fi

echo "=== Building Rocq mechanization ==="
cd "$MECH_DIR"
make clean > /dev/null 2>&1 || true
if ! make; then
  echo "FAIL: mechanization build failed"
  exit 1
fi

echo
echo "=== Checking no Admitted and all Axioms cited ==="
if ! make check-no-admit; then
  echo "FAIL: no-Admitted check failed"
  exit 1
fi

echo
echo "=== Verifying §21.3.1 theorems present in Distributed.v ==="
DIST_V="$MECH_DIR/Distributed.v"
if [ ! -f "$DIST_V" ]; then
  echo "FAIL: Distributed.v not found at $DIST_V (spec-3.0.5 §21.3.1 mechanization missing)"
  exit 1
fi
required_theorems="eventual_delivery causal_consistency no_global_snapshot read_own_writes barrier_extension_via_eventual_delivery das_convergence"
for thm in $required_theorems; do
  if ! grep -qE "^Theorem[[:space:]]+$thm" "$DIST_V"; then
    echo "FAIL: required theorem '$thm' missing from Distributed.v"
    exit 1
  fi
done
echo "OK: all 6 required §21.3.1 theorems present"

if [ ! -f "$MECH_DIR/Distributed.vo" ]; then
  echo "FAIL: Distributed.vo not produced (compile failed silently or _CoqProject not updated)"
  exit 1
fi
echo "OK: Distributed.vo built"

echo
echo "=== Mechanization passes all checks ==="
echo "Files built:"
find "$MECH_DIR" -name '*.vo' | sort
echo

coq_version=$(coqc --version 2>&1 | head -1)
echo "Rocq version: $coq_version"
echo

exit 0
