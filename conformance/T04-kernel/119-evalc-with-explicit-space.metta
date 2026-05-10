; §06.5 — evalc 5 in any explicit space; the result form preserves
; the space as a grounded reference (whose printed form contains a
; runtime address). Use `case` to assert the structural shape
; portably (just check it does not raise an error).
!(case (evalc 5 (new-space))
  (((Error $a $c) errored)
   ($_ ok)))
