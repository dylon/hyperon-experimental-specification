; Test: fv() and apply_bindings_to_atom_and_retain recurse into
; grounded atoms (specifically Bindings-as-grounded produced by
; collapse-bind). Spec: §4.5a, §4.5a.2 Bindings-as-grounded clause,
; §4.5a.4 bisimilarity implication.
;
; Scenario: a collapse-bind inside a chain produces a Bindings
; grounded atom referencing a variable $y. The outer chain then
; drops $y from scope. If the implementation fails to recurse into
; the Bindings grounded atom, the result will contain a dangling $y.
; Conforming implementations either rename $y to a retained
; representative or substitute its resolved value.
!(chain (collapse-bind (superpose ((unify $y a Empty $y)
                                   (unify $y b Empty $y))))
        $bs
        (done $bs))
