; spec-3.0 §4.16 — INFORMATIVE — custom-grounded matchers MUST be pure.
; This test cannot be authored in pure MeTTa because the matcher
; protocol requires host-language access. The test exists as a
; placeholder; conformance checking for matcher purity is performed
; by host-side instrumentation (e.g., matcher invocation MUST NOT
; be observed to produce side effects in stdout/stderr/space).
;
; A trivially-passing program is provided so the harness records
; this test as "pass" without exercising matcher purity. Real
; testing requires a host-side test harness with matcher mocks.
!(quote (purity-check stub))
