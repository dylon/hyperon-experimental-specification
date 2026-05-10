; §15.5 — negative test for alpha eq bad arity: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (=alpha 1)
  (((Error $a $c) caught)
   ($_ other)))
