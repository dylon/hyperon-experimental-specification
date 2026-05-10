"""MeTTa Specification — Conformance Test Harness

Reference implementation of the spec-3.0 conformance test harness.

Usage:
    python3 verification/run-conformance.py --target metta-repl --profile Kernel

Architecture:
- parser.py   : parses MeTTa atoms from their text form for comparison
- alpha.py    : α-equivalence / multi-set comparison per §4.8.2, §19.3
- runner.py   : subprocess invocation of the target MeTTa implementation
- harness.py  : main test loop with profile filtering and reporting
"""

__version__ = "3.0.0"
