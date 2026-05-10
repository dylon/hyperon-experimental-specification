#!/usr/bin/env bash
# Run all verification checks and produce a summary report.

set -eu
cd "$(dirname "$0")"

echo "====================================================="
echo "  MeTTa Spec Verification"
echo "====================================================="
echo

echo "=== Cross-reference integrity ==="
bash xref-check.sh || true
echo

echo "=== Symbol coverage (spec → HE direction) ==="
bash symbol-coverage.sh || true
echo

echo "=== HE → spec coverage (informational) ==="
bash he-coverage.sh || true
echo

echo "=== Conformance tests ==="
HE_BIN="/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/target/release/metta-repl"
if [ -x "$HE_BIN" ]; then
    LD_LIBRARY_PATH="${LD_LIBRARY_PATH:-}:${HOME}/.pyenv/versions/3.12.12/lib" \
    PYTHONPATH="${PYTHONPATH:-}:/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/venv/lib/python3.12/site-packages:/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/python" \
    python3 run-conformance.py --target "$HE_BIN" --profile Core || true
else
    echo "  (HE binary not found at $HE_BIN; skipping)"
fi
echo

echo "Done."
