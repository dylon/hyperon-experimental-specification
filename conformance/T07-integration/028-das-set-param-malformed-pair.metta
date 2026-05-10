; Test: das-set-param! with a malformed argument (not a 2-element
; key/value pair) produces an arity Error. Reaches the error path
; without network I/O: argument shape is validated locally against
; the shared Properties table.
;
; Spec: §17.4 (das-set-param! Errors).
; spec-3.0.6: arity is 1 (the (key value) Expression), not 2 — no &das.
!(import! &self das)
!(das-set-param! (max_answers))
