; Test: BindingsSet is a multi-set; collapse-bind preserves multiplicity.
; If two independent derivations produce the same result, collapse-bind
; yields a two-element expression.
; Spec: §04.5.3 — multi-set contract requires multiplicity preservation.
(= (leaf) a)
(= (leaf) a)  ; deliberately registered twice
!(collapse (leaf))
