; spec-3.0 §3.3.2, §4.15 — variable IDs in error atoms are
; non-observable; conformance comparators α-normalize before comparison.
; This test causes the interpreter to emit an Error with a fresh
; variable; the harness's α-comparator must accept any variable name/ID.
!(get-type $unbound-var-with-no-type-decl)
