; Test: das-get-params! returns () after printing the parameter
; table. The print is a side effect; the test checks only the return
; value (Unit) since stdout content is implementation-defined
; formatting.
;
; Spec: §17.4 (das-get-params!).
; spec-3.0.6: arity is 0, not 1 — no &das argument.
!(import! &self das)
!(das-get-params!)
