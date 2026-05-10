; Test: M-GND-CUSTOM-LEFT takes precedence over M-GND-CUSTOM-RIGHT.
; Spec: §04.1.1 — the left-side custom matcher is tried first.
; This test uses built-in grounded atoms whose cross-variant equality
; is implemented via Number's custom equality (§18.6.1).
;
; Number::Integer(1) ≈ Number::Float(1.0) relies on type promotion
; in the left-matcher of Number. The match succeeds with empty bindings.
!(match-types Number Number $rest (found))
!(match-types Number %Undefined% $rest (found))
!(match-types %Undefined% Number $rest (found))
