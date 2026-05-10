; Test: add-mode type-check failure with pragma! type-check auto causes
; the runner to TERMINATE.
; Spec: §10.9 — the third error kind. Without the pragma, the add
; directive succeeds silently and subsequent directives continue.
; With the pragma, the add directive produces an Error atom AND the
; runner halts before reaching the next directive.

!(pragma! type-check auto)
(: + (-> Number Number Number))
; The next line is ill-typed. With type-check auto, this TERMINATEs.
(: bogus (-> Symbol Number Number))
(= (bogus $s $n) (+ $s $n))
!(bogus foo 5)
; Below this line should NEVER run.
!"should-not-be-reached"
