; Test: apply_bindings_to_atom_and_retain renames a dropped variable
; to a retained class representative (via §4.7a.0 `representative`).
; Spec: §4.7a.0, §4.7a, §19.3 (observation modulo α).
;
; Scenario: two variables $x and $y are unified via a match;
; $y leaves scope at frame exit, $x is retained. The propagated
; atom must reference $x (or an α-equivalent), not a dangling $y.
;
; The outer (function …) boundary is the frame-exit trigger.
!(function
  (chain (unify $y $x $y Empty)
         $result
         (return ($result in-scope))))
