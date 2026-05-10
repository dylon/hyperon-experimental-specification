; spec-3.0 §9.8.2 — per-module pragma scoping. Pragma set in one
; module's scope MUST NOT leak to other modules.
;
; Limitation: this test exercises the spec rule, but actual
; verification requires a multi-module scenario (this single-file test
; is a placeholder demonstrating the per-module read mechanism).
;
; Expected behaviour: pragma set in the top module is visible to the
; top module's read; absence of leak is verified by the more elaborate
; T07/051-053 suite.
!(pragma! type-check off)
!(pragma! type-check)
