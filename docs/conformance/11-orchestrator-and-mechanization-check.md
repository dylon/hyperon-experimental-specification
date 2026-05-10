# 11 — Orchestrator and Mechanization Check

This file documents the two top-level scripts that tie
together every check the spec ecosystem provides:

- `verification/verify-all.sh` — runs every consistency
  check.
- `verification/check-mechanization.sh` — verifies the
  Rocq mechanization builds and contains no `Admitted`.

For deeper detail on the mechanization itself, the
`../verification/` subtree is the reference; this file
covers the *operational* tooling.

---

## 11.1 `verify-all.sh`

The full content of `verification/verify-all.sh`:

```bash
#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"

echo "====================================================="
echo "  MeTTa Spec Verification"
echo "====================================================="

echo "=== Cross-reference integrity ==="
bash xref-check.sh || true

echo "=== Symbol coverage (spec → HE direction) ==="
bash symbol-coverage.sh || true

echo "=== HE → spec coverage (informational) ==="
bash he-coverage.sh || true

echo "=== Conformance tests ==="
bash run-conformance.sh Core || true

echo "Done."
```

It runs four checks in sequence:

1. `xref-check.sh` — every `§NN.M` reference resolves.
2. `symbol-coverage.sh` — every Appendix B symbol is
   referenced elsewhere.
3. `he-coverage.sh` — informational HE → spec coverage.
4. `run-conformance.sh Core` — conformance run at Core
   profile against `metta-repl`.

Each step uses `|| true` so a failure in one does not
abort the others. The orchestrator's purpose is to *report*
across all checks; each individual script reports its own
exit status.

To run:

```bash
cd /path/to/metta-specification
./verification/verify-all.sh
```

The script does NOT call `check-mechanization.sh` (which
requires `coqc` in PATH and is much slower). Run it
separately when you want the full guarantee.

### 11.1.1 Recommended invocation

For a release-grade check:

```bash
cd /path/to/metta-specification
./verification/verify-all.sh
./verification/check-mechanization.sh
```

If you have a vendor's MeTTa binary, you may also want:

```bash
python3 verification/run-conformance.py \
    --target /path/to/your-runtime \
    --profile Full \
    --features "random,json,fileio" \
    --json-report /tmp/your-runtime.json
```

The four together cover: cross-reference integrity, spec
internal consistency, HE coverage, conformance against HE,
formal mechanization, and conformance against your specific
runtime.

---

## 11.2 `check-mechanization.sh`

The script:

```bash
#!/usr/bin/env bash
set -eu
SPEC_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MECH_DIR="$SPEC_DIR/mechanization"

if [ ! -d "$MECH_DIR" ]; then
  echo "FAIL: mechanization directory not found"
  exit 1
fi

if ! command -v coqc > /dev/null 2>&1; then
  echo "SKIP: coqc not found in PATH. Install Rocq 9.x."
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

echo "=== Mechanization passes all checks ==="
```

Three steps:

1. **Verify Rocq is installed.** If `coqc` is missing, exit
   0 with `SKIP` (so CI on a host without Rocq does not
   fail the whole pipeline).
2. **Build the mechanization.** `make clean && make` in
   `mechanization/`. Builds all 16 `.v` files. Failure
   exits non-zero.
3. **Run `make check-no-admit`.** Verifies that:
   - No `.v` file contains `Admitted.`.
   - Every `Axiom` declaration has a preceding
     `(* AXIOM-CITE: ... *)` comment.

### 11.2.1 The `check-no-admit` Makefile target

From `mechanization/Makefile`:

```makefile
check-no-admit:
    @echo "Checking no Admitted in any .v file..."
    @if grep -rn 'Admitted\.' *.v Examples/*.v 2>/dev/null; then \
        echo "FAIL: Admitted found"; exit 1; \
    else \
        echo "OK: no Admitted"; \
    fi
    @echo "Checking each Axiom has a citation..."
    @for f in $$(find . -name '*.v'); do \
        grep -nE '^Axiom ' $$f | while read line; do \
            lineno=$$(echo "$$line" | cut -d: -f1); \
            prev=$$(sed -n "$$((lineno-1))p" $$f); \
            if ! echo "$$prev" | grep -q 'AXIOM-CITE:'; then \
                echo "FAIL: $$f:$$lineno: Axiom without preceding AXIOM-CITE comment"; \
                exit 1; \
            fi; \
        done; \
    done
    @echo "OK: every Axiom has a citation"
```

The first check is a simple `grep -r 'Admitted\.'`. The
second iterates over every `Axiom` declaration and verifies
the immediately preceding line has an `AXIOM-CITE:`
comment. The format of these comments is documented in
[`../verification/axiom-catalog.md`](../verification/axiom-catalog.md).

---

## 11.3 The "absolute no-Admitted" policy

The spec's mechanization policy (per CLAUDE.md and the
master `README.md`) is:

> **No `Admitted` proofs.** Every theorem, lemma, and
> corollary in `mechanization/` ends with `Qed`. The only
> non-mechanically-checked propositions are explicit
> `Axiom` declarations, each of which must be backed by a
> citation to a published proof or specification clause.

The rationale is that an `Admitted` is a hidden `Axiom`
without a paper trail. Future readers cannot tell what was
genuinely proven and what was deferred. Forcing every
deferral to be an explicit `Axiom` with a citation makes
the trust radius auditable.

The `check-no-admit` target enforces this policy
mechanically. The
[`../verification/axiom-catalog.md`](../verification/axiom-catalog.md)
documents every cited axiom with its DOI / ISBN.

As of spec-3.0.4, the mechanization has 12 cited axioms and
zero `Admitted`. The catalogue covers Newman 1942, Huet 1980,
Plotkin 1981, Pierce 2002, Winskel 1993, Boolos/Burgess/Jeffrey
2007, Bourbaki, Mac Lane & Birkhoff 1999, Mitchell 1996,
Park 1981, and the Coq reference manual.

---

## 11.4 The `systemd-run` memory-safe invocation

For large mechanization builds, the project's CLAUDE.md
specifies a memory-safe Rocq invocation:

```bash
systemd-run --user --scope \
    -p MemoryMax=96G \
    -p CPUQuota=1800% \
    -p IOWeight=30 \
    -p TasksMax=200 \
    ./verification/check-mechanization.sh
```

What each flag does:

- `--user --scope` — run in the user session, not as
  root, and within a temporary scope (clean up after).
- `-p MemoryMax=96G` — cap RSS at 96 GB. The hardware on
  which this is tested has 252 GB; 96 GB is ~50%, leaving
  generous headroom.
- `-p CPUQuota=1800%` — allow up to 18 cores' worth of
  CPU. Adjust to your hardware.
- `-p IOWeight=30` — reduce IO priority so concurrent
  workloads remain responsive.
- `-p TasksMax=200` — cap thread count.

These limits prevent a runaway Coq compilation from making
the system unresponsive. They are a CLAUDE.md
recommendation; for everyday use, plain `make` is fine.

---

## 11.5 Recommended CI configuration

For projects that want to gate merges on conformance:

```yaml
# .github/workflows/conformance.yml (illustrative; not
# present in the repo today)
on: [push, pull_request]
jobs:
  conformance:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Install Python deps
        run: pip install pyyaml
      - name: Run all spec consistency checks
        run: ./verification/verify-all.sh
      - name: Install Rocq
        run: |
          # ... install instructions for Rocq 9.1.0 ...
      - name: Run mechanization check
        run: ./verification/check-mechanization.sh
```

The repo does not currently include CI workflows; running
`verify-all.sh` and `check-mechanization.sh` manually
before each release is the current discipline.

---

## 11.6 Common operational mistakes

### 11.6.1 Forgetting to install Coq

`check-mechanization.sh` exits 0 with `SKIP` when `coqc` is
absent. If you intended to run the mechanization check, you
got a false-positive pass. Always verify:

```bash
coqc --version
```

returns Rocq 9.1.0 (or whichever version the spec is
targeting at the time you read this) before relying on
`check-mechanization.sh`'s output.

### 11.6.2 Stale build artefacts

`make clean` is run inside `check-mechanization.sh`, but
not inside `verify-all.sh`. If you have a partially-built
mechanization from a previous run, `verify-all.sh` does not
exercise it. Run `check-mechanization.sh` separately for a
fresh build.

### 11.6.3 Running on uncommitted spec changes

If you have uncommitted edits to a spec file, the cross-
reference checks may fail in ways that look unrelated to
your change. Commit your changes (or stash them) before
declaring the failures real.

### 11.6.4 Treating `he-coverage.sh` as a fail signal

`he-coverage.sh` is informational only. It exits 0
unconditionally. Output should be reviewed manually but is
not a release blocker.

---

## 11.7 The full release-grade sequence

For a spec PATCH or MINOR release:

```bash
cd /path/to/metta-specification

# 1. All consistency checks
./verification/verify-all.sh

# 2. Mechanization
./verification/check-mechanization.sh

# 3. Conformance against HE (sanity check; should pass clean)
python3 verification/run-conformance.py \
    --target metta-repl \
    --profile Full \
    --features "random,json,fileio" \
    --exit-on-fail

# 4. (Optional) Run against any other vendor implementations
#    you care about and update their baseline reports.
```

Steps 1–3 together cover: spec internal integrity,
mechanization soundness, and HE conformance. Passing all
three is the bar for release.

---

## 11.8 What to read next

- **For the mechanization in depth.** Go to
  [`../verification/03-mechanization-tour.md`](../verification/03-mechanization-tour.md).
- **For the bisim proof recipe (formal complement).** Go
  to
  [`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md).
- **For the public-claim machinery.** Go to
  [`../verification/09-verification-and-release.md`](../verification/09-verification-and-release.md).
