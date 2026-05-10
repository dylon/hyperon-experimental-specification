# Verification Harness

This directory contains scripts that verify spec↔HE consistency:

1. `xref-check.sh` — validates that every reserved symbol in Appendix
   B has a defining section reference, and every cross-reference
   (e.g., `§06.4`) resolves to an existing section.

2. `run-conformance.sh` — runs the conformance suite under an
   implementation and compares output to `.expected.yaml` files.

3. `stdlib-op-roundtrip.sh` — for each stdlib operation with a
   normative example in §11–§16, runs the example under HE and
   verifies the output matches the spec's expected output.

4. `minimal-examples-check.sh` — runs the minimal-MeTTa examples
   from `docs/minimal-metta.md` (switch, reduce, Turing machine) under
   HE and under a spec-derived reference, verifying observational
   equivalence.

5. `he-coverage.sh` — enumerates symbols registered in HE source
   (via `register_token`, `grounded_op!`, and `(@doc …)` heads in
   stdlib `.metta` files) and reports any that are NOT present in
   Appendix B. Informational only; does not fail verification.
   This is the inverse of `symbol-coverage.sh` and helps catch
   future drift between HE and the spec.

## Requirements

- Rust toolchain (for building HE).
- Python 3 (for harness scripting).
- `metta-repl` binary from HE built and in PATH.
- PyYAML.

## Running everything

```bash
./verify-all.sh
```

This runs all verification scripts and produces a final report.
