; Test: apply_bindings_to_atom_and_retain substitutes a resolved value
; when representative() returns None (no retained class member).
; Spec: §4.7a.0 (None branch), §4.7a pseudocode L644.
;
; Scenario: a variable $y is bound to concrete value 42 (no class
; edge). On frame exit, $y leaves scope; representative($y, V, θ)
; returns None. The fall-through substitutes 42 directly into the
; propagated atom.
!(function
  (chain (unify $y 42 $y Empty)
         $result
         (return (value-was $result))))
