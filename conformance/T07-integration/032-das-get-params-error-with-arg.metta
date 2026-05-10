; Test: das-get-params! rejects ANY argument with a strict-arity
; Error. Covers HE's das.rs:402-404 args.len() != 0 check.
;
; Spec: §17.4 das-get-params! (spec-3.0.6 added the strict-arity
; Error row).
!(import! &self das)
!(das-get-params! some-arg)
