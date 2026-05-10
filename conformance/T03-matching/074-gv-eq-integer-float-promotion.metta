; spec §18.6.0 + §04.1.1: Gnd × Gnd matching uses gv_eq (host-provided
; equivalence), not Leibniz equality. HE's Number type promotes Integer
; and Float when numerically equal, so (unify 1 1.0 ...) succeeds.
!(unify 1 1.0 promoted not-promoted)
