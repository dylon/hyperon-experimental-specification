; Test: get-type on an ill-typed expression returns the symbol `Empty`
; (NOT the unit atom `()`).
; Spec: §12.10 `get-type` — when every synthesized type is an error
; type, result is `Empty`. Earlier drafts said `()`; corrected in
; spec-2.2.
;
; Strategy: `(+ 5 "hello")` is ill-typed (+ wants Number Number, got
; Number String). `get-type` on it should return `Empty`.

(: + (-> Number Number Number))

!(get-type (+ 5 "hello"))
