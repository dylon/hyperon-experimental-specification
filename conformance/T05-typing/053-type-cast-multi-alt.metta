; Test: type_cast preserves every alternative in a multi-alt
; BindingsSet. Spec: §7.3 (spec-2.3 pseudocode clarification),
; §4.1 BindingsSet multi-set semantics.
;
; Scenario: declare an atom with multiple candidate types; cast to
; a type that matches more than one candidate. The cast must return
; every matching alternative, not a single representative.
(: thing Alpha)
(: thing Beta)
(: f (-> Alpha Done))
(: f (-> Beta Done))
!(f thing)
